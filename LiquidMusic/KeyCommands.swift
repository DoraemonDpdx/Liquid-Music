import AppKit
import SwiftUI

/// The website's single-key shortcuts, plus the ones every Mac music app has.
struct KeyCommands {
    static let key = "usesSiteShortcuts"

    struct Group: Identifiable {
        let title: String
        let rows: [(action: String, keys: String)]
        var id: String { title }
    }

    static let groups = [
        Group(title: "Playback", rows: [
            ("Play or pause", "Space or ;"), ("Next song", "J, ⇧N, or ⌘→"), ("Previous song", "K, ⇧P, or ⌘←"),
            ("Forward 10 seconds", "L or ⇧→"), ("Back 10 seconds", "H or ⇧←"),
            ("Forward 1 second", "⇧L or ⌃⇧→"), ("Back 1 second", "⇧H or ⌃⇧←"),
            ("Shuffle", "S"), ("Repeat", "R"),
        ]),
        Group(title: "General", rows: [
            ("Louder", "= or ⌘↑"), ("Quieter", "- or ⌘↓"), ("Mute", "M"), ("Now Playing", "Q or ⌘0"), ("Full screen", "F"),
            ("Like the song", "+"), ("Dislike the song", "_"), ("This list", "?"),
        ]),
        Group(title: "Go To", rows: [
            ("Home", "G, then H"), ("Explore", "G, then E"), ("Library", "G, then L"), ("Settings", "G, then ,  or ⌘,"), ("Search", "/ or ⌘F"),
        ]),
    ]

    let app: AppModel
    private var player: Player { app.player }
    /// When G was pressed. The next key picks a page.
    private var goPressed: Date?

    init(app: AppModel) { self.app = app }

    /// Returns whether the key did something.
    mutating func handle(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !modifiers.contains(.command), !modifiers.contains(.option) else { return false }
        if event.charactersIgnoringModifiers == " " {
            guard modifiers.isEmpty, !NSApp.isFullKeyboardAccessEnabled else { return false }
            if !event.isARepeat { player.togglePlayback() }
            return true
        }
        guard UserDefaults.standard.object(forKey: Self.key) as? Bool ?? true else { return false }
        if modifiers.contains(.shift), let step: TimeInterval = switch event.specialKey {
        case .rightArrow: 1
        case .leftArrow: -1
        default: nil
        } {
            player.seek(by: modifiers.contains(.control) ? step : step * 10)
            return true
        }
        guard !modifiers.contains(.control), let typed = event.characters, typed.count == 1 else { return false }
        if let pressed = goPressed {
            goPressed = nil
            if pressed.timeIntervalSinceNow > -1.5, go(to: typed) { return true }
        }
        switch typed {
        case "l": player.seek(by: 10)
        case "h": player.seek(by: -10)
        case "L": player.seek(by: 1)
        case "H": player.seek(by: -1)
        case "=": player.volume = min(player.volume + 0.05, 1)
        case "-": player.volume = max(player.volume - 0.05, 0)
        default:
            // Holding these down shouldn't fire them again.
            if event.isARepeat { return Self.once.contains(typed) }
            return press(typed)
        }
        return true
    }

    private static let once: Set = [";", "j", "N", "k", "P", "s", "r", "m", "q", "f", "+", "_", "/", "?", "g"]

    private mutating func press(_ typed: String) -> Bool {
        switch typed {
        case ";": player.togglePlayback()
        case "j", "N": player.skipForward()
        case "k", "P": player.skipBack()
        case "s": player.toggleShuffle()
        case "r": player.cycleRepeat()
        case "m": player.toggleMute()
        case "q": if player.current != nil { app.showsNowPlaying.toggle() }
        case "f": NSApp.keyWindow?.toggleFullScreen(nil)
        case "+": if let track = player.current { app.toggleLike(track) }
        case "_": if let track = player.current { app.toggleDislike(track) }
        case "/": app.focusSearch()
        case "?": app.infoSheet = .shortcuts
        case "g": goPressed = .now
        default: return false
        }
        return true
    }

    private func go(to typed: String) -> Bool {
        let target: Section
        switch typed {
        case "h": target = .home
        case "e": target = .explore
        case "l": target = .playlists
        case ",": target = .settings
        default: return false
        }
        app.showsNowPlaying = false
        app.section = target
        app.path = []
        return true
    }
}

/// Listens for keys while nobody is typing.
struct KeyMonitor: NSViewRepresentable {
    let app: AppModel

    func makeNSView(context: Context) -> MonitorView { MonitorView(commands: KeyCommands(app: app)) }
    func updateNSView(_ view: MonitorView, context: Context) {}

    final class MonitorView: NSView {
        private var commands: KeyCommands
        private var monitor: Any?

        init(commands: KeyCommands) {
            self.commands = commands
            super.init(frame: .zero)
        }

        @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func viewDidMoveToWindow() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, let window, event.window === window, window.attachedSheet == nil,
                      !(window.firstResponder is NSText) else { return event }
                return commands.handle(event) ? nil : event
            }
        }
    }
}
