import AppKit
import InnertubeKit
import SwiftUI

extension NSPasteboard {
    static func copy(_ text: String) {
        general.clearContents()
        general.setString(text, forType: .string)
    }
}

/// Everything there is to do with a song, wherever it's listed.
struct TrackMenu: View {
    let track: Track
    var edits: TrackRow.Edits?
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") { player.playNext(track) }
        Button("Add to Queue", systemImage: "text.append") { player.addToQueue(track) }
        Button("Start Mix", systemImage: "dot.radiowaves.left.and.right") { player.playRadio(from: track) }
        Divider()
        Button(app.isLiked(track) ? "Remove Like" : "Like", systemImage: app.isLiked(track) ? "heart.slash" : "heart") { app.toggleLike(track) }
        Button(app.isDisliked(track) ? "Remove Dislike" : "Dislike", systemImage: app.isDisliked(track) ? "hand.thumbsdown.fill" : "hand.thumbsdown") { app.toggleDislike(track) }
        Button("Save to Playlist…", systemImage: "plus") { app.addToPlaylist(track) }
        DownloadItems(track: track)
        if let edits {
            Divider()
            if let up = edits.moveUp { Button("Move Up", systemImage: "arrow.up", action: up) }
            if let down = edits.moveDown { Button("Move Down", systemImage: "arrow.down", action: down) }
            Button("Remove from Playlist", systemImage: "trash", role: .destructive, action: edits.remove)
        }
        Divider()
        if let album = track.album?.endpoint { Button("Go to Album", systemImage: "square.stack") { app.open(album) } }
        ForEach(track.artists.filter { $0.endpoint != nil }, id: \.self) { artist in
            Button("Go to \(artist.text)", systemImage: "music.microphone") { artist.endpoint.map(app.open) }
        }
        Button("View Song Credits", systemImage: "info.circle") { app.infoSheet = .credits(track) }
        Divider()
        Button("Copy Link", systemImage: "link") { NSPasteboard.copy(track.webURL.absoluteString) }
        ShareLink(item: track.webURL) { Label("Share…", systemImage: "square.and.arrow.up") }
    }
}

/// What YouTube's player offers on a right click, for the current track.
struct PlayerMenu: View {
    let track: Track
    @Environment(AppModel.self) private var app

    var body: some View {
        PlayerOptions(app: app)
        Divider()
        TrackMenu(track: track)
    }
}

/// Also used by the menu bar, which has no environment to read the models from.
struct PlayerOptions: View {
    let app: AppModel
    private var player: Player { app.player }

    var body: some View {
        Toggle("Loop Song", systemImage: "repeat.1", isOn: Binding(
            get: { player.queue.repeatMode == .one }, set: { player.setRepeat($0 ? .one : .off) }
        ))
        Picker("Playback Speed", systemImage: "gauge.with.dots.needle.67percent", selection: Binding(get: { player.rate }, set: { player.rate = $0 })) {
            ForEach(player.rates, id: \.self) { Text(PlayerFormat.speed($0)).tag($0) }
        }
        .pickerStyle(.menu)
        SleepTimerMenu(player: player)
        if let setting = player.features.voiceBoost {
            Toggle("Voice Boost", systemImage: "person.wave.2", isOn: Binding(get: { setting.isOn }, set: player.setVoiceBoost))
                .disabled(!setting.isAvailable)
        }
        if let captions = player.features.captions {
            Toggle("Captions", systemImage: "captions.bubble", isOn: Binding(get: { captions.isOn }, set: player.setCaptions))
        }
        Divider()
        Button("Copy Link at Current Time", systemImage: "clock") {
            player.current.map { NSPasteboard.copy($0.webURL(at: player.time).absoluteString) }
        }
        .disabled(player.current == nil || player.isAd)
        Button("Copy Embed Code", systemImage: "chevron.left.forwardslash.chevron.right") {
            player.current.map { NSPasteboard.copy(PlayerFormat.embedCode($0)) }
        }
        .disabled(player.current == nil)
        Button("Copy Debug Info", systemImage: "ladybug") {
            Task {
                if let text = await player.debugText() { NSPasteboard.copy(text) } else { app.notice = "The player has nothing to report yet." }
            }
        }
        .disabled(player.current == nil || player.isPlayingFile)
        Button("Stats for Nerds", systemImage: "chart.xyaxis.line") { app.infoSheet = .stats }
            .disabled(player.current == nil || player.isPlayingFile)
    }
}

struct SleepTimerMenu: View {
    let player: Player
    var title = "Sleep Timer"

    var body: some View {
        Menu(title, systemImage: "moon.zzz") {
            if case .at(let date) = player.sleepTimer {
                Text("Pauses at \(date.formatted(date: .omitted, time: .shortened))")
            }
            Toggle("Off", isOn: Binding(get: { player.sleepTimer == .off }, set: { _ in player.cancelSleepTimer() }))
            Divider()
            ForEach([10, 15, 20, 30, 45, 60], id: \.self) { minutes in
                Button("\(minutes) Minutes") { player.setSleepTimer(minutes: minutes) }
            }
            Toggle("End of Song", isOn: Binding(
                get: { player.sleepTimer == .endOfTrack }, set: { $0 ? player.sleepAtEndOfTrack() : player.cancelSleepTimer() }
            ))
            .disabled(player.current == nil)
        }
    }
}

enum PlayerFormat {
    static func speed(_ rate: Double) -> String {
        rate == 1 ? "Normal" : rate.formatted(.number.precision(.fractionLength(0...2))) + "×"
    }

    static func embedCode(_ track: Track) -> String {
        let title = track.title.replacing("&", with: "&amp;").replacing("\"", with: "&quot;")
        return "<iframe width=\"560\" height=\"315\" src=\"https://www.youtube.com/embed/\(track.videoID)\" title=\"\(title)\" allow=\"autoplay; encrypted-media\" allowfullscreen></iframe>"
    }
}

/// An album, artist, or playlist.
struct CardMenu: View {
    let card: Card
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        if let id = card.playlistID, card.shuffleID == nil {
            Button("Play", systemImage: "play") { player.play(playlistID: id) }
            Button("Shuffle", systemImage: "shuffle") { player.play(playlistID: id, shuffled: true) }
        }
        if let id = card.shuffleID { Button("Shuffle", systemImage: "shuffle") { player.play(playlistID: id) } }
        if let id = card.mixID { Button("Start Mix", systemImage: "dot.radiowaves.left.and.right") { player.play(playlistID: id) } }
        Button("Open", systemImage: "arrow.right.circle") { app.open(card.endpoint) }
        Divider()
        Button("Copy Link", systemImage: "link") { NSPasteboard.copy(card.webURL.absoluteString) }
        ShareLink(item: card.webURL) { Label("Share…", systemImage: "square.and.arrow.up") }
    }
}

/// Everything on an album or playlist page, taken together.
struct TracksMenu: View {
    let tracks: [Track]
    let link: URL?
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        if !tracks.isEmpty {
            Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") { player.playNext(tracks) }
            Button("Add to Queue", systemImage: "text.append") { player.addToQueue(tracks) }
            Button("Save to New Playlist…", systemImage: "plus") { app.newPlaylist(adding: tracks) }
            let missing = tracks.filter { $0.isPlayable && !app.downloads.isDownloaded($0) }
            Button(missing.count == 1 ? "Download 1 Song" : "Download \(missing.count) Songs", systemImage: "arrow.down.circle") { app.download(missing) }
                .disabled(missing.isEmpty)
        }
        if let link {
            Divider()
            Button("Copy Link", systemImage: "link") { NSPasteboard.copy(link.absoluteString) }
            ShareLink(item: link) { Label("Share…", systemImage: "square.and.arrow.up") }
        }
    }
}

/// The ••• at the end of a row.
struct MoreButton<Items: View>: View {
    @ViewBuilder let items: Items

    var body: some View {
        Menu { items } label: {
            Image(systemName: "ellipsis").frame(width: 24, height: 24).contentShape(.rect)
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
        .help("More")
        .accessibilityLabel("More")
    }
}

// MARK: - Sheets

enum InfoSheet: Identifiable {
    case credits(Track)
    case stats, shortcuts

    var id: String {
        switch self {
        case .credits(let track): "credits-\(track.videoID)"
        case .stats: "stats"
        case .shortcuts: "shortcuts"
        }
    }
}

struct InfoSheetView: View {
    let sheet: InfoSheet
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            switch sheet {
            case .credits(let track): CreditsView(track: track)
            case .stats: StatsView()
            case .shortcuts: ShortcutsView()
            }
            Divider()
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 440, height: 480)
    }
}

private struct CreditsView: View {
    let track: Track
    @Environment(AppModel.self) private var app
    @State private var credits: SongCredits?
    @State private var error: (any Error)?
    @State private var attempt = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ArtworkView(artwork: track.artwork, width: 56, cornerRadius: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title).font(.headline).lineLimit(2)
                    Text(track.artistLine).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
            Divider()
            Group {
                if let credits, !credits.roles.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            ForEach(credits.roles, id: \.self) { role in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(role.title).font(.callout).foregroundStyle(.secondary)
                                    Text(role.names.joined(separator: "\n")).textSelection(.enabled)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                    }
                } else if credits != nil {
                    ContentUnavailableView("No credits", systemImage: "info.circle", description: Text("YouTube Music has no credits for this one."))
                } else if let error {
                    LoadFailedView(error: error) { attempt += 1 }
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task(id: attempt) {
            error = nil
            do {
                credits = try await app.client.credits(for: track.videoID)
            } catch where !error.isCancellation {
                self.error = error
            } catch {}
        }
    }
}

private struct ShortcutsView: View {
    var body: some View {
        VStack(spacing: 0) {
            Text("Keyboard Shortcuts").font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(KeyCommands.groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.title).font(.headline).foregroundStyle(.secondary)
                            ForEach(group.rows, id: \.action) { row in
                                HStack {
                                    Text(row.action)
                                    Spacer()
                                    Text(row.keys).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
    }
}

private struct StatsView: View {
    @Environment(Player.self) private var player
    @State private var stats: [String: String] = [:]

    /// YouTube's own names, in the order it shows them.
    private static let rows = [
        ("video_id_and_cpn", "Video ID / sCPN"), ("dims_and_frames", "Viewport / Frames"), ("resolution", "Current / Optimal Res"),
        ("volume", "Volume / Normalized"), ("codecs", "Codecs"), ("color", "Color"), ("bandwidth_kbps", "Connection Speed"),
        ("network_activity_bytes", "Network Activity"), ("buffer_health_seconds", "Buffer Health"),
        ("playback_categories", "Playback Categories"), ("debug_info", "Mystery Text"), ("date", "Date"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Stats for Nerds").font(.headline)
                Spacer()
                Button("Copy", systemImage: "doc.on.doc") {
                    NSPasteboard.copy(shown.map { "\($0.1): \(stats[$0.0] ?? "")" }.joined(separator: "\n"))
                }
                .disabled(shown.isEmpty)
            }
            .padding(20)
            Divider()
            if shown.isEmpty {
                ContentUnavailableView("Nothing to report", systemImage: "chart.xyaxis.line", description: Text("Play something to see how it’s streaming."))
            } else {
                ScrollView {
                    Grid(alignment: .topLeading, horizontalSpacing: 14, verticalSpacing: 9) {
                        ForEach(shown, id: \.0) { key, title in
                            GridRow {
                                Text(title).foregroundStyle(.secondary)
                                Text(stats[key] ?? "").monospacedDigit().textSelection(.enabled)
                            }
                        }
                    }
                    .font(.callout)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .task {
            while !Task.isCancelled {
                stats = await player.stats()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private var shown: [(String, String)] { Self.rows.filter { stats[$0.0] != nil } }
}

// MARK: - Skipping ads

/// A place for YouTube's own Skip button, shown while it offers one.
struct SkipAdButton: View {
    @Environment(Player.self) private var player

    var body: some View {
        if let button = player.skipButton {
            SkipAdSlot(player: player, button: button)
                .frame(width: button.width, height: button.height)
                .transition(.opacity)
        }
    }
}

private struct SkipAdSlot: View {
    let player: Player
    let button: CGRect

    var body: some View {
        WindowSlot { player.placeSkipButton(at: $0, in: $1) } remove: { player.placeSkipButton(at: nil, in: nil) }
    }
}

/// Where YouTube's own picture goes in Now Playing. It lies in a window above this one, so it leaves for sheets.
struct VideoSlot: View {
    let player: Player
    /// Clicks reach the picture only during ads.
    let isAd: Bool
    @State private var hasSettled = false
    @State private var frame = CGRect.zero

    var body: some View {
        Group {
            if hasSettled {
                WindowSlot(version: [frame.minX, frame.minY, frame.width, isAd ? 1 : 0]) { player.placeVideo(at: $0, in: $1) } remove: { player.hideVideo() }
            } else {
                Color.clear
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0 }
        // Now Playing slides in first.
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            hasSettled = true
        }
        .accessibilityLabel("Video")
    }
}

/// Reports where a view is on screen, for a window that has to lie exactly over it.
private struct WindowSlot: NSViewRepresentable {
    var version: [CGFloat] = []
    let place: (CGRect, NSWindow) -> Void
    let remove: () -> Void

    func makeNSView(context: Context) -> SlotView { SlotView() }

    func updateNSView(_ view: SlotView, context: Context) {
        view.onPlace = place
        view.onRemove = remove
        view.place()
        // This runs before a moved view has its new frame.
        Task { view.place() }
    }

    static func dismantleNSView(_ view: SlotView, coordinator: ()) { view.remove() }

    final class SlotView: NSView {
        var onPlace: (CGRect, NSWindow) -> Void = { _, _ in }
        var onRemove: () -> Void = {}
        private var observers: [any NSObjectProtocol] = []
        private var isRemoved = false

        override func layout() {
            super.layout()
            place()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            guard let window else { return remove() }
            isRemoved = false
            // The window above follows this one by itself, except when this one goes away, changes size, or shows a sheet.
            for name in [NSWindow.willMiniaturizeNotification, NSWindow.willCloseNotification, NSWindow.willBeginSheetNotification] {
                observe(name, window) { $0.onRemove() }
            }
            for name in [NSWindow.didDeminiaturizeNotification, NSWindow.didResizeNotification, NSWindow.didEndSheetNotification] {
                observe(name, window) { $0.place() }
            }
            // A child window hides along with this one, which would pause the music.
            observe(NSApplication.willHideNotification, NSApp) { $0.onRemove() }
            observe(NSApplication.didUnhideNotification, NSApp) { $0.place() }
            place()
        }

        private func observe(_ name: Notification.Name, _ sender: AnyObject, _ action: @escaping @MainActor (SlotView) -> Void) {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: sender, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { if let self { action(self) } }
            })
        }

        func place() {
            guard !isRemoved, let window, !window.isMiniaturized, window.isVisible, window.attachedSheet == nil, !NSApp.isHidden, bounds.width > 0 else { return }
            onPlace(window.convertToScreen(convert(bounds, to: nil)), window)
        }

        func remove() {
            isRemoved = true
            onRemove()
        }
    }
}
