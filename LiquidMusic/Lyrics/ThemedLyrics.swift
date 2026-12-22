import AppKit
import InnertubeKit
import OSLog
import SwiftUI
import WebKit

/// Lyrics drawn by Better Lyrics' own renderer, so marketplace themes look the way they were written.
struct ThemedLyrics: NSViewRepresentable {
    struct Extra: Equatable {
        var latin: String?
        var translation: String?
    }

    let theme: ThemeLibrary.Installed
    let lyrics: Lyrics
    let extras: [Int: Extra]
    let isWordByWord: Bool
    let offset: Double
    let zoom: CGFloat
    let player: Player

    func makeCoordinator() -> Stage { Stage() }

    func makeNSView(context: Context) -> WKWebView { context.coordinator.webView }

    func updateNSView(_ view: WKWebView, context: Context) {
        let stage = context.coordinator
        stage.onSeek = { [player, offset] in player.seek(to: max($0 - offset, 0)) }
        if view.pageZoom != zoom { view.pageZoom = zoom }
        stage.theme = theme.style
        stage.song = Stage.Song(lyrics: lyrics, isWordByWord: isWordByWord)
        stage.extras = extras
        // Ads have their own clock, so the song waits at its start.
        stage.sync(
            time: player.isAd ? 0 : player.time + offset, isPlaying: player.isPlaying && !player.isAd, rate: player.rate
        )
    }

    static func dismantleNSView(_ view: WKWebView, coordinator: Stage) { coordinator.close() }
}

/// The web page the renderer runs in, and what it was last told.
final class Stage: NSObject {
    struct Song: Equatable {
        let lyrics: Lyrics
        let isWordByWord: Bool
    }

    let webView: WKWebView
    var onSeek: (TimeInterval) -> Void = { _ in }
    var theme: LyricsThemeStyle? { didSet { if theme != oldValue { sendTheme() } } }
    var song: Song? { didSet { if song != oldValue { sendSong() } } }
    var extras: [Int: ThemedLyrics.Extra] = [:] { didSet { if extras != oldValue { sendExtras() } } }

    private var isReady = false
    private let log = Logger(subsystem: "app.liquidmusic", category: "Themes")

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        webView = WKWebView(frame: .zero, configuration: configuration)
        // Lets the artwork behind the lyrics show through.
        webView.setValue(false, forKey: "drawsBackground")
        super.init()
        guard let url = Bundle.main.url(forResource: "LyricsStage", withExtension: "js"),
              let script = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("LyricsStage.js is missing from the bundle")
            return
        }
        configuration.userContentController.addUserScript(
            WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )
        configuration.userContentController.add(WeakHandler(self), name: "stage")
        webView.navigationDelegate = self
        webView.loadHTMLString(Self.page, baseURL: nil)
    }

    func close() {
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
        webView.stopLoading()
    }

    func sync(time: TimeInterval, isPlaying: Bool, rate: Double) {
        call("stage.sync(time, isPlaying, rate)", ["time": time, "isPlaying": isPlaying, "rate": rate])
    }

    private func sendTheme() {
        guard let theme else { return }
        call("return stage.setTheme(source, isRICS)", ["source": theme.source, "isRICS": theme.isRICS])
    }

    private func sendSong() {
        guard let song else { return }
        call("stage.setLyrics(lines, credits)", [
            "lines": Self.lines(song),
            "credits": (song.lyrics.source.map { [["text": $0]] } ?? []) + song.lyrics.credits.map { ["text": $0.text, "url": $0.url.absoluteString] },
        ])
        sendExtras()
    }

    private func sendExtras() {
        let values = extras.map { index, extra in
            var value: [String: Any] = ["index": index]
            value["latin"] = extra.latin
            value["translation"] = extra.translation
            return value
        }
        call("stage.setExtras(Object.fromEntries(values.map((value) => [value.index, value])))", ["values": values])
    }

    private func call(_ script: String, _ arguments: [String: Any]) {
        guard isReady else { return }
        Task {
            do {
                let result = try await webView.callAsyncJavaScript(script, arguments: arguments, contentWorld: .page)
                if let problems = result as? [String], !problems.isEmpty {
                    log.notice("Theme compiled with problems: \(problems.joined(separator: "; "), privacy: .public)")
                }
            } catch {
                log.error("Lyrics stage failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// The renderer's own format: milliseconds, and instrumental breaks spelled out.
    static func lines(_ song: Song) -> [[String: Any]] {
        let lines = song.lyrics.lines
        guard song.lyrics.isSynced else {
            return lines.enumerated().map { ["index": $0, "words": $1.text, "startTimeMs": 0, "durationMs": 0] }
        }
        var result: [[String: Any]] = []
        for (index, line) in lines.enumerated() {
            guard let start = line.start else { continue }
            let next = lines[(index + 1)...].lazy.compactMap(\.start).first
            let isBlank = line.text.allSatisfy { $0.isWhitespace || $0 == "♪" }
            let end = isBlank ? next ?? start : line.words.last?.end ?? next ?? start + 5
            if isBlank {
                addBreak(from: start, to: end)
                continue
            }
            var entry: [String: Any] = [
                "index": index, "words": line.text, "startTimeMs": start * 1000, "durationMs": max(end - start, 0.1) * 1000,
            ]
            if song.isWordByWord, !line.words.isEmpty {
                entry["parts"] = line.words.map {
                    ["words": $0.text, "startTimeMs": $0.start * 1000, "durationMs": ($0.end - $0.start) * 1000]
                }
            }
            if result.isEmpty { addBreak(from: 0, to: start) }
            result.append(entry)
            if !line.words.isEmpty, let next { addBreak(from: end, to: next) }
        }
        return result

        func addBreak(from start: TimeInterval, to end: TimeInterval) {
            guard end - start > 6 else { return }
            result.append(["words": "", "startTimeMs": start * 1000, "durationMs": (end - start) * 1000, "isInstrumental": true])
        }
    }

    /// A theme is a stylesheet and nothing else: the page takes pictures and fonts from it, never scripts.
    /// The elements carry the names they have on YouTube Music, since themes look for them. Declarations
    /// in the layer win over any theme that would move or hide the lyrics while restyling that site's layout.
    private static let page = """
    <!doctype html><html lang="en" dark><head><meta charset="utf-8">
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline' https:; img-src https: data:; font-src https: data:">
    <style>
    @layer app {
      :root { color-scheme: dark !important; }
      html, body, ytmusic-app, ytmusic-player-page, #side-panel, #tab-renderer {
        display: block !important; position: static !important; box-sizing: border-box !important;
        width: 100% !important; max-width: none !important; min-width: 0 !important;
        height: 100vh !important; max-height: none !important; margin: 0 !important; padding: 0 !important;
        background: transparent !important; opacity: 1 !important; visibility: visible !important;
        transform: none !important; border: 0 !important; -webkit-mask-image: none !important;
      }
      html, body { overflow: hidden !important; }
      #tab-renderer { overflow: hidden auto !important; scrollbar-width: none !important; padding: 0 2rem !important; }
      braccato-lyrics { display: block !important; }
      #credits { font: 500 1.4rem system-ui !important; color: white !important; padding: 0 0 6rem !important; }
      #credits a { color: inherit !important; }
      #credits > * { display: block !important; margin-top: 0.4em !important; }
    }
    :root { --blyrics-font-family: system-ui, sans-serif; --noto-sans-universal: system-ui; }
    .blyrics-container { padding-top: var(--blyrics-padding-top, 2rem); }
    </style></head>
    <body><ytmusic-app><ytmusic-player-page id="player-page" player-page-open player-ui-state="PLAYER_PAGE_OPEN">
    <div id="side-panel" class="side-panel ytmusic-player-page"><ytmusic-tab-renderer id="tab-renderer" class="ytmusic-player-page">
    <div id="blyrics-wrapper"></div><div id="credits"></div>
    </ytmusic-tab-renderer></div></ytmusic-player-page></ytmusic-app></body></html>
    """
}

extension Stage: WKNavigationDelegate {
    /// Only the page itself ever loads here.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        action.request.url?.absoluteString == "about:blank" ? .allow : .cancel
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        isReady = false
        webView.loadHTMLString(Self.page, baseURL: nil)
    }
}

extension Stage: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        switch body["type"] as? String {
        case "ready":
            isReady = true
            sendTheme()
            sendSong()
        case "seek":
            if let time = body["time"] as? Double { onSeek(time) }
        case "open":
            // Only the credits' links, which came from the app.
            if let text = body["url"] as? String, let credit = song?.lyrics.credits.first(where: { $0.url.absoluteString == text }) {
                NSWorkspace.shared.open(credit.url)
            }
        case "error":
            log.error("Lyrics stage: \(body["message"] as? String ?? "unknown", privacy: .public)")
        default: break
        }
    }
}

/// The web view keeps its message handler alive, and the handler owns the web view.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: Stage?
    init(_ target: Stage) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
