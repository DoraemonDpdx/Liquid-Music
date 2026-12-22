import InnertubeKit
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Interface.key) private var interface = Interface.glass
    @AppStorage(ReleaseNote.seenKey) private var seenNote = ""
    private let updater = Updater.shared
    @State private var pageArea: CGRect = .zero

    var body: some View {
        @Bindable var app = app
        Group {
            switch interface {
            case .glass: glassLayout
            case .site: SiteLayout().environment(\.isSite, true)
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.4), value: app.isInNowPlaying)
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.35), value: app.isInSettings)
        .onChange(of: interface) { Appearance.applyStored() }
        .sheet(isPresented: $app.showsSignIn) { SignInView() }
        .sheet(isPresented: $app.showsWhatsNew, onDismiss: { seenNote = ReleaseNote.latest.id }) {
            WhatsNewView(note: .latest) { app.showsWhatsNew = false }
        }
        .overlay {
            if updater.isShown { UpdateScreen().ignoresSafeArea().transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.03))) }
        }
        .animation(.smooth(duration: 0.35), value: updater.isShown)
        .task {
            // Once the first page has settled, and never over the update screen.
            try? await Task.sleep(for: .seconds(1))
            if seenNote != ReleaseNote.latest.id, !updater.isShown, !app.showsSignIn { app.showsWhatsNew = true }
        }
        .sheet(item: $app.playlistSheet) { PlaylistSheetView(sheet: $0) }
        .sheet(item: $app.infoSheet) { InfoSheetView(sheet: $0) }
        .alert("Something went wrong", isPresented: Binding(get: { app.notice != nil }, set: { if !$0 { app.notice = nil } })) {
            Button("OK") {}
        } message: {
            Text(app.notice ?? "")
        }
        .alert("Before you download", isPresented: Binding(get: { app.downloadsToConfirm != nil }, set: { if !$0 { app.downloadsToConfirm = nil } })) {
            Button("Download") { app.confirmDownloads() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("YouTube’s terms allow downloads only through its own apps or with permission. Save only music you have the right to keep, such as your own or freely licensed songs.")
        }
        .modifier(AccentTint())
        .background { KeyMonitor(app: app) }
        // The window draws this outside the view tree, so it has to be handed the player.
        .containerBackground(for: .window) { WindowBackdrop().environment(player) }
        // The picture floats in a window of its own, so it has to go before the page slides away.
        .onChange(of: app.isInNowPlaying) { if !app.isInNowPlaying { player.hideVideo() } }
        .task {
            AppDelegate.openMain = {
                openWindow(id: "main")
                NSApp.activate()
            }
            LiveActivity.shared.start(following: player)
            Updater.shared.start()
            LinkRouter.open = { link in
                openWindow(id: "main")
                app.open(link)
            }
            await app.account.refresh()
        }
    }

    private var glassLayout: some View {
        @Bindable var app = app
        return ZStack {
            NavigationSplitView {
                SidebarView()
                    .navigationSplitViewColumnWidth(min: 200, ideal: 235, max: 300)
            } detail: {
                NavigationStack(path: $app.path) {
                    SectionView(section: app.section)
                        .id(app.section)
                        .modifier(AboveMiniPlayer(area: $pageArea))
                        .navigationDestination(for: BrowseEndpoint.self) {
                            BrowseView(endpoint: $0).modifier(AboveMiniPlayer(area: $pageArea))
                        }
                }
            }
            .inspector(isPresented: Binding(get: { app.panel != nil && !app.isInSettings }, set: { if !$0 { app.panel = nil } })) {
                SidePanel()
                    .inspectorColumnWidth(min: 320, ideal: 340, max: 440)
            }
            .modifier(SearchField())
            .toolbarVisibility(app.isInNowPlaying ? .hidden : .automatic, for: .windowToolbar)
            .accessibilityHidden(app.isInNowPlaying)

            MiniPlayer(area: pageArea)

            if app.isInNowPlaying {
                NowPlayingView()
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    .zIndex(1)
            }
        }
    }
}

/// The one mini player. It floats above the split view, so moving between pages never touches it.
private struct MiniPlayer: View {
    /// The page area, between the sidebar and the side panel.
    let area: CGRect
    @Environment(AppModel.self) private var app

    var body: some View {
        if app.showsMiniPlayer {
            PlayerBar()
                .padding(.horizontal, 16)
                .padding(.bottom, PlayerBar.margin)
                .frame(width: area.width)
                .padding(.leading, area.minX)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

/// Keeps a page's last rows clear of the mini player, and reports where pages are.
private struct AboveMiniPlayer: ViewModifier {
    @Binding var area: CGRect
    @Environment(AppModel.self) private var app

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaBar(edge: .bottom) {
                if !app.isInSettings { Color.clear.frame(height: PlayerBar.height + PlayerBar.margin) }
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { area = $0 }
    }
}

struct SidebarView: View {
    @Environment(AppModel.self) private var app
    @AppStorage(AccentChoice.key) private var accent = AccentChoice.automatic

    var body: some View {
        @Bindable var app = app
        List(selection: Binding(get: { app.section }, set: { if let new = $0 { select(new) } })) {
            // Sidebar icons take their colour from the list, not from the tint around it.
            Group {
                SwiftUI.Section {
                    rows(Section.discover)
                    if !app.submittedQuery.isEmpty { rows([.search]) }
                }
                SwiftUI.Section("Library") { rows(Section.library) }
                if app.account.isSignedIn { playlists }
            }
            .listItemTint(AccentChoice.color(accent))
        }
        .background(NeutralSelection(isOn: accent != AccentChoice.automatic))
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 8) {
                UpdateButton()
                HStack(spacing: 4) {
                    ProfileButton()
                    settingsButton
                }
            }
            .padding(10)
        }
    }

    private func select(_ section: Section) {
        if section == app.section { app.path = [] } else { app.section = section }
    }

    private func rows(_ sections: [Section]) -> some View {
        ForEach(sections) { section in
            Label(section.title, systemImage: section.symbol)
                .badge(section == .downloads ? app.downloads.activeCount : 0)
                .tag(section)
        }
    }

    private var playlists: some View {
        SwiftUI.Section {
            ForEach(app.playlists.cards, id: \.endpoint.id) { card in
                Label(app.playlists.title(of: card), systemImage: "music.note.list")
                    .lineLimit(1)
                    .tag(Section.playlist(id: PlaylistLibrary.id(of: card)))
                    .contextMenu {
                        Button("Play") { app.player.play(playlistID: PlaylistLibrary.id(of: card)) }
                        Button("Shuffle") { app.player.play(playlistID: PlaylistLibrary.id(of: card), shuffled: true) }
                    }
            }
        } header: {
            HStack {
                Text("Your Playlists")
                Spacer()
                Button("New Playlist", systemImage: "plus") { app.newPlaylist() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .help("New Playlist")
            }
        }
    }

    private var settingsButton: some View {
        Button { app.openSettings() } label: {
            Image(systemName: "gearshape")
                .foregroundStyle(app.isInSettings ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: 20, height: 20)
        }
        .controlSize(.large)
        .help("Settings")
        .accessibilityLabel("Settings")
        .accessibilityAddTraits(app.isInSettings ? .isSelected : [])
    }
}

/// A focused sidebar paints its selected row in the Mac's accent, which SwiftUI can't change.
/// With a colour of the app's own, the list gives up keyboard focus, so the row stays neutral.
private struct NeutralSelection: NSViewRepresentable {
    let isOn: Bool

    func makeNSView(context: Context) -> FinderView { FinderView() }
    func updateNSView(_ view: FinderView, context: Context) {
        view.isOn = isOn
        view.apply()
    }

    final class FinderView: NSView {
        var isOn = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        func apply() {
            // The list joins the window after this view does.
            Task { [weak self] in
                guard let self, let list = sidebarList() else { return }
                list.refusesFirstResponder = isOn
                if isOn, let window, window.firstResponder === list { window.makeFirstResponder(nil) }
            }
        }

        private func sidebarList() -> NSTableView? {
            var ancestor = superview
            while let view = ancestor {
                if let list = Self.firstList(in: view) { return list }
                ancestor = view.superview
            }
            return nil
        }

        private static func firstList(in view: NSView) -> NSTableView? {
            if let list = view as? NSTableView { return list }
            for child in view.subviews { if let list = firstList(in: child) { return list } }
            return nil
        }
    }
}
