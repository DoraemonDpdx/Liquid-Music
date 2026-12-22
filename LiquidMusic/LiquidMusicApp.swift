import InnertubeKit
import SwiftUI

@main
struct LiquidMusicApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var app = AppModel()
    @AppStorage(MenuBarPlayer.key) private var showsMenuBar = true

    var body: some Scene {
        Window("Liquid Music", id: "main") {
            RootView()
                .environment(app)
                .environment(app.player)
                .frame(minWidth: 860, minHeight: 560)
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            SidebarCommands()
            PlaybackCommands(app: app)
        }
        MenuBarExtra(isInserted: $showsMenuBar) {
            MenuBarPlayer().environment(app).environment(app.player)
        } label: {
            MenuBarLabel(player: app.player)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Opens the main window. Static, since SwiftUI puts a delegate of its own in front of this one, and
    /// `NSApp.delegate` returns that.
    static var openMain: (() -> Void)?

    func applicationWillFinishLaunching(_ notification: Notification) {
        Appearance.applyStored()
    }

    func application(_ application: NSApplication, open urls: [URL]) { LinkRouter.receive(urls) }

    /// Music keeps playing with the window closed.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// The hidden playback window counts as visible to AppKit, so reopening is handled here.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard let openMain = Self.openMain else { return true }
        openMain()
        return false
    }

    /// The Live Activity goes when the app does. This waits in place, since a delayed answer never comes when
    /// the app quits from inside a task, as an update does.
    func applicationWillTerminate(_ notification: Notification) {
        guard LiveActivity.isSupported else { return }
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            await LiveActivity.endAll()
            done.signal()
        }
        _ = done.wait(timeout: .now() + 1)
    }
}

struct PlaybackCommands: Commands {
    let app: AppModel
    @Environment(\.openWindow) private var openWindow
    private var player: Player { app.player }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Playlist…") {
                openWindow(id: "main")
                app.newPlaylist()
            }
            .keyboardShortcut("n")
            Button("Join Playlist…") {
                openWindow(id: "main")
                app.joinPlaylist()
            }
        }
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") {
                openWindow(id: "main")
                Updater.shared.open()
            }
            Button("What’s New in Liquid Music") {
                openWindow(id: "main")
                app.showsWhatsNew = true
            }
        }
        CommandGroup(replacing: .appSettings) {
            Button("Settings…") {
                openWindow(id: "main")
                app.openSettings()
            }
            .keyboardShortcut(",")
        }
        CommandGroup(after: .textEditing) {
            Button("Search") { app.focusSearch() }
                .keyboardShortcut("f")
        }
        CommandMenu("Playback") {
            // Space is handled by RootView, so it still types a space in text fields.
            Button(player.isPlaying ? "Pause" : "Play") { player.togglePlayback() }
                .disabled(player.current == nil)
            Button("Next") { player.skipForward() }
                .keyboardShortcut(.rightArrow)
                .disabled(!player.canSkip)
            Button("Previous") { player.skipBack() }
                .keyboardShortcut(.leftArrow)
                .disabled(!player.canSkip)
            Button("Save to Playlist…") { player.current.map(app.addToPlaylist) }
                .disabled(player.current == nil)
            Button("View Song Credits") {
                openWindow(id: "main")
                app.infoSheet = player.current.map(InfoSheet.credits)
            }
            .disabled(player.current == nil)
            Divider()
            Button("Increase Volume") { player.volume = min(player.volume + 0.1, 1) }
                .keyboardShortcut(.upArrow)
            Button("Decrease Volume") { player.volume = max(player.volume - 0.1, 0) }
                .keyboardShortcut(.downArrow)
            Button(player.isMuted ? "Unmute" : "Mute") { player.toggleMute() }
            Divider()
            Button("Like") { player.current.map(app.toggleLike) }.disabled(player.current == nil)
            Button("Dislike") { player.current.map(app.toggleDislike) }.disabled(player.current == nil)
            Divider()
            Toggle("Shuffle", isOn: Binding(get: { player.queue.isShuffled }, set: { _ in player.toggleShuffle() }))
            Picker("Repeat", selection: Binding(get: { player.queue.repeatMode }, set: { player.setRepeat($0) })) {
                Text("Off").tag(PlayQueue.RepeatMode.off)
                Text("All").tag(PlayQueue.RepeatMode.all)
                Text("One").tag(PlayQueue.RepeatMode.one)
            }
            Toggle("Autoplay Similar Music", isOn: Binding(get: { player.autoplay }, set: { player.autoplay = $0 }))
            Divider()
            PlayerOptions(app: app)
        }
        CommandGroup(replacing: .help) {
            Button("Keyboard Shortcuts") {
                openWindow(id: "main")
                app.infoSheet = .shortcuts
            }
        }
        CommandGroup(before: .sidebar) {
            Button("Now Playing") { app.showsNowPlaying.toggle() }
                .keyboardShortcut("0")
                .disabled(player.current == nil)
            Button("Up Next") { app.togglePanel(.queue) }
                .keyboardShortcut("u", modifiers: [.command, .option])
            Button("Lyrics") { app.togglePanel(.lyrics) }
                .keyboardShortcut("l", modifiers: [.command, .option])
            Button("Related") { app.togglePanel(.related) }
                .keyboardShortcut("r", modifiers: [.command, .option])
            Button("Comments") { app.togglePanel(.comments) }
                .keyboardShortcut("c", modifiers: [.command, .option])
            Divider()
        }
    }
}
