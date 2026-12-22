import AppKit
import InnertubeKit
import OSLog
import WebKit

/// Plays audio through YouTube Music's own web player, kept in a hidden window.
/// Using the real player means ads, Premium, and DRM behave as they do on the website.
final class PlaybackEngine: NSObject {
    struct State {
        var videoID: String?
        var isAd: Bool
        var time: TimeInterval
        var duration: TimeInterval?
        var isPaused: Bool
        var isBuffering: Bool
        /// Where YouTube's Skip button is on its page, while an ad can be skipped.
        var skipButton: CGRect?
    }

    enum Event {
        case state(State)
        case ended(videoID: String?)
        case failed(videoID: String?, reason: String?)
        case features(PlayerFeatures)
        case play, pause, next, previous
        case seek(TimeInterval)
    }

    var onEvent: (Event) -> Void = { _ in }

    private static let pageSize = NSSize(width: 480, height: 320)
    private let webView: PlayerWebView
    private let window: NSWindow
    private var volume = 1.0
    private var rate = 1.0
    private var metadata: Track?
    private enum Surface { case hidden, skipButton, video }
    private var surface = Surface.hidden
    private let log = Logger(subsystem: "app.liquidmusic", category: "playback")

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = SessionStore.shared.webData
        configuration.mediaTypesRequiringUserActionForPlayback = []
        // A small page makes the player choose a small video stream. Audio is unaffected.
        let frame = NSRect(origin: .zero, size: Self.pageSize)
        webView = PlayerWebView(frame: frame, configuration: configuration)
        webView.customUserAgent = InnertubeClient.userAgent

        // WebKit suspends views that aren't in a visible window, so this one is on screen but unseen.
        window = PlayerWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        // Music goes on when the app is hidden.
        window.canHide = false
        window.alphaValue = 0.01
        window.ignoresMouseEvents = true
        window.isExcludedFromWindowsMenu = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        window.setAccessibilityElement(false)
        window.isOpaque = false
        window.backgroundColor = .clear
        let content = NSView(frame: frame)
        content.wantsLayer = true
        content.addSubview(webView)
        window.contentView = content
        super.init()

        if let url = Bundle.main.url(forResource: "PlayerBridge", withExtension: "js"),
           let source = try? String(contentsOf: url, encoding: .utf8) {
            configuration.userContentController.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            )
        } else {
            assertionFailure("PlayerBridge.js is missing from the bundle")
        }
        configuration.userContentController.add(self, name: "player")
        webView.navigationDelegate = self
    }

    func load(_ track: Track) {
        metadata = track
        if window.parent == nil { window.orderBack(nil) }
        Task {
            await SessionStore.shared.restored()
            // Switching in place is much faster than a page load, once there is a page.
            let switched = try? await webView.callAsyncJavaScript(
                "return window.liquid?.load(id) ?? false", arguments: ["id": track.videoID], contentWorld: .page
            ) as? Bool
            guard metadata?.videoID == track.videoID else { return }
            if switched == true {
                pushMetadata()
            } else {
                webView.load(URLRequest(url: track.webURL))
            }
        }
    }

    func play() { run("window.liquid?.play()") }
    func pause() { run("window.liquid?.pause()") }
    func stop() { run("window.liquid?.stop()") }
    func seek(to time: TimeInterval) { run("window.liquid?.seek(time)", ["time": time]) }

    func setVolume(_ volume: Double) {
        self.volume = volume
        run("window.liquid?.setVolume(value)", ["value": (volume * 100).rounded()])
    }

    func setRate(_ rate: Double) {
        self.rate = rate
        run("window.liquid?.setRate(value)", ["value": rate])
    }

    func setVoiceBoost(_ isOn: Bool) { run("window.liquid?.setVoiceBoost(on)", ["on": isOn]) }

    func setCaptions(_ isOn: Bool) { run("window.liquid?.setCaptions(on)", ["on": isOn]) }

    func stats() async -> [String: String] {
        let result = try? await webView.callAsyncJavaScript("return window.liquid?.stats() ?? {}", contentWorld: .page)
        return result as? [String: String] ?? [:]
    }

    func debugText() async -> String? {
        try? await webView.callAsyncJavaScript("return window.liquid?.debugText() ?? null", contentWorld: .page) as? String
    }

    // MARK: Showing the page

    /// Moves the page's own Skip button over `target`, in screen coordinates, with everything around it cut away.
    /// The player ignores scripted clicks, so the listener has to press the real button.
    func showSkipButton(_ button: CGRect, at target: CGRect, above parent: NSWindow) {
        guard surface != .video else { return }
        surface = .skipButton
        webView.setFrameOrigin(NSPoint(x: -button.minX, y: button.maxY - Self.pageSize.height))
        reveal(NSRect(
            x: target.midX - button.width / 2, y: target.midY - button.height / 2, width: button.width, height: button.height
        ), cornerRadius: button.height / 2, takesClicks: true, above: parent)
    }

    func hideSkipButton() { if surface == .skipButton { hide() } }

    /// Shows YouTube's own picture at `target`, in screen coordinates. Ads take clicks, so they can be skipped there.
    func showVideo(at target: CGRect, takesClicks: Bool, above parent: NSWindow) {
        if surface != .video {
            surface = .video
            run("window.liquid?.setShowsVideo(true)")
        }
        reveal(target, cornerRadius: 14, takesClicks: takesClicks, above: parent)
        webView.frame = NSRect(origin: .zero, size: target.size)
    }

    func hideVideo() {
        guard surface == .video else { return }
        run("window.liquid?.setShowsVideo(false)")
        hide()
    }

    private func reveal(_ frame: NSRect, cornerRadius: CGFloat, takesClicks: Bool, above parent: NSWindow) {
        window.contentView?.layer?.cornerRadius = cornerRadius
        window.contentView?.layer?.masksToBounds = true
        window.setFrame(frame, display: true)
        window.ignoresMouseEvents = !takesClicks
        window.alphaValue = 1
        window.setAccessibilityElement(true)
        if window.parent !== parent {
            window.parent?.removeChildWindow(window)
            parent.addChildWindow(window, ordered: .above)
        }
    }

    private func hide() {
        surface = .hidden
        window.parent?.removeChildWindow(window)
        window.alphaValue = 0.01
        window.ignoresMouseEvents = true
        window.setAccessibilityElement(false)
        window.contentView?.layer?.cornerRadius = 0
        webView.frame = NSRect(origin: .zero, size: Self.pageSize)
        window.setFrame(NSRect(origin: .zero, size: Self.pageSize), display: true)
        window.orderBack(nil)
    }

    /// Drops the page so the next track loads with the current sign-in.
    func reset() {
        metadata = nil
        webView.load(URLRequest(url: URL(string: "about:blank")!))
    }

    private func pushMetadata() {
        guard let track = metadata else { return }
        var info: [String: Any] = ["title": track.title, "artist": track.artistLine, "album": track.album?.text ?? ""]
        if let artwork = track.artwork {
            info["artwork"] = [["src": artwork.url(pixels: 544).absoluteString]]
        }
        run("window.liquid?.setMetadata(info)", ["info": info])
    }

    private func run(_ script: String, _ arguments: [String: Any] = [:]) {
        Task {
            do {
                _ = try await webView.callAsyncJavaScript(script, arguments: arguments, contentWorld: .page)
            } catch {
                log.error("Player command failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}

/// WebKit pauses a page whose window is covered by others. Music has to go on behind them.
private final class PlayerWindow: NSWindow {
    override var occlusionState: NSWindow.OcclusionState { .visible }
}

/// What YouTube's player can do for the current track.
struct PlayerFeatures: Equatable {
    struct Setting: Equatable {
        var isOn: Bool
        /// Off limits for some tracks.
        var isAvailable: Bool
    }

    var rates: [Double] = []
    /// `nil` when the player doesn't offer it for this track.
    var voiceBoost: Setting?
    var captions: Setting?
}

private extension PlayerFeatures {
    init(_ body: [String: Any]) {
        func setting(_ key: String) -> Setting? {
            guard let value = body[key] as? [String: Any] else { return nil }
            return Setting(isOn: value["isOn"] as? Bool ?? false, isAvailable: value["isAvailable"] as? Bool ?? false)
        }
        self.init(rates: body["rates"] as? [Double] ?? [], voiceBoost: setting("voiceBoost"), captions: setting("captions"))
    }
}

private extension CGRect {
    init?(page: [String: Double]) {
        guard let x = page["x"], let y = page["y"], let width = page["width"], let height = page["height"] else { return nil }
        self.init(x: x, y: y, width: width, height: height)
    }
}

/// Its window never becomes key, so the first click has to count.
private final class PlayerWebView: WKWebView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

extension PlaybackEngine: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.securityOrigin.host == "music.youtube.com",
              let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        let videoID = body["videoID"] as? String
        switch type {
        case "ready":
            setVolume(volume)
            setRate(rate)
            if surface == .video { run("window.liquid?.setShowsVideo(true)") }
            pushMetadata()
        case "features":
            onEvent(.features(PlayerFeatures(body)))
        case "state":
            onEvent(.state(State(
                videoID: videoID, isAd: body["ad"] as? Bool ?? false,
                time: body["time"] as? Double ?? 0, duration: body["duration"] as? Double,
                isPaused: body["paused"] as? Bool ?? true, isBuffering: body["buffering"] as? Bool ?? false,
                skipButton: (body["skip"] as? [String: Double]).flatMap(CGRect.init(page:))
            )))
        case "ended":
            onEvent(.ended(videoID: videoID))
        case "failed":
            onEvent(.failed(videoID: videoID, reason: body["reason"] as? String))
        case "command":
            switch body["action"] as? String {
            case "play": onEvent(.play)
            case "pause": onEvent(.pause)
            case "nexttrack": onEvent(.next)
            case "previoustrack": onEvent(.previous)
            case "seekto": if let time = body["time"] as? Double { onEvent(.seek(time)) }
            default: break
            }
        default: break
        }
    }
}

extension PlaybackEngine: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Regions with cookie-consent law get a notice first, and only the user can answer it.
        if webView.url?.host()?.hasPrefix("consent.") == true {
            onEvent(.failed(videoID: metadata?.videoID, reason: "YouTube is asking for cookie consent. Choose Sign In to answer it."))
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        if (error as? URLError)?.code == .cancelled { return }
        onEvent(.failed(videoID: metadata?.videoID, reason: error.localizedDescription))
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        log.error("Web content process ended")
        onEvent(.failed(videoID: metadata?.videoID, reason: "The player stopped unexpectedly."))
    }
}
