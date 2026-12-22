import InnertubeKit
import SwiftUI

/// How the window is laid out. Pages, playback, and menus are the same in both.
enum Interface: String, CaseIterable {
    static let key = "interface"
    case glass, site

    static var current: Interface { UserDefaults.standard.string(forKey: key).flatMap(Interface.init) ?? .glass }

    var title: String {
        switch self {
        case .glass: "Liquid Glass"
        case .site: "YouTube Music"
        }
    }
}

extension EnvironmentValues {
    /// Whether the view is inside the website layout.
    @Entry var isSite = false
}

enum SiteColor {
    static let page = Color(red: 0.012, green: 0.012, blue: 0.012)
    static let bar = Color(red: 0.13, green: 0.13, blue: 0.13)
    static let raised = Color(red: 0.16, green: 0.16, blue: 0.16)
    static let line = Color.white.opacity(0.12)
    static let red = Color(red: 1, green: 0, blue: 0.2)

    /// Each mood keeps one colour.
    static func stripe(for title: String) -> Color {
        let sum = title.unicodeScalars.reduce(0) { ($0 * 31 + Int($1.value)) % 360 }
        return Color(hue: Double(sum) / 360, saturation: 0.65, brightness: 0.9)
    }
}

// MARK: - Styles

struct SiteCircleStyle: ButtonStyle {
    let size: CGFloat
    var isProminent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.4, weight: .medium))
            .foregroundStyle(isProminent ? .black : .white)
            .frame(width: size, height: size)
            .background(isProminent ? .white : .white.opacity(0.1), in: .circle)
            .contentShape(.circle)
            .opacity(isEnabled ? configuration.isPressed ? 0.7 : 1 : 0.4)
    }
}

struct SitePillStyle: ButtonStyle {
    var isProminent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.medium)
            .foregroundStyle(isProminent ? .black : .white)
            .padding(.horizontal, 12)
            .frame(minWidth: 34, minHeight: 34)
            .background(isProminent ? .white : .white.opacity(configuration.isPressed ? 0.15 : 0), in: .capsule)
            .overlay { if !isProminent { Capsule().strokeBorder(.white.opacity(0.2)) } }
            .contentShape(.capsule)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct SiteChipStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.medium)
            .foregroundStyle(isOn ? .black : .white)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(isOn ? .white : .white.opacity(configuration.isPressed ? 0.2 : 0.1), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
    }
}

/// Capitals with a line under the chosen one.
struct SiteTabs<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { value, title in
                let isOn = value == selection
                Button { selection = value } label: {
                    Text(title.uppercased())
                        .font(.system(size: 13, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(isOn ? .primary : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .overlay(alignment: .bottom) { if isOn { Rectangle().fill(.white).frame(height: 2) } }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .overlay(alignment: .bottom) { SiteColor.line.frame(height: 1) }
    }
}

// MARK: - Window

/// The YouTube Music website's arrangement, in native views: a bar on top, a guide on the left, and the
/// player along the bottom.
struct SiteLayout: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("siteGuideCollapsed") private var isCollapsed = false

    private static let library: [Section] = [.playlists, .songs, .likedSongs, .albums, .artists, .subscriptions, .shows, .downloads, .history]

    var body: some View {
        @Bindable var app = app
        VStack(spacing: 0) {
            SiteTopBar(isCollapsed: $isCollapsed).zIndex(1)
            HStack(spacing: 0) {
                SiteGuide(isMini: isCollapsed || app.isInNowPlaying)
                ZStack {
                    VStack(spacing: 0) {
                        if app.path.isEmpty, Self.library.contains(app.section) {
                            GlassChips(label: "Library", options: Self.library.map { ($0, $0.title) }, selection: app.section) { app.section = $0 }
                                .contentMargins(.horizontal, 24, for: .scrollContent)
                                .padding(.vertical, 14)
                        }
                        NavigationStack(path: $app.path) {
                            SectionView(section: app.section)
                                .id(app.section)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .toolbarVisibility(.hidden, for: .windowToolbar)
                                .navigationDestination(for: BrowseEndpoint.self) {
                                    BrowseView(endpoint: $0)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .navigationBarBackButtonHidden()
                                        .toolbarVisibility(.hidden, for: .windowToolbar)
                                }
                        }
                    }
                    .accessibilityHidden(app.isInNowPlaying)
                    if app.isInNowPlaying {
                        SitePlayerPage().transition(reduceMotion ? .opacity : .move(edge: .bottom))
                    }
                }
                .clipped()
            }
            if player.current != nil || player.isLoading { SitePlayerBar() }
        }
        // The top bar takes the title bar's place, beside the window's buttons.
        .ignoresSafeArea(.container, edges: .top)
        .background(SiteColor.page)
        .toolbarVisibility(.hidden, for: .windowToolbar)
    }
}

private struct SiteTopBar: View {
    @Binding var isCollapsed: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 14) {
                icon("Guide", "line.3.horizontal") { isCollapsed.toggle() }
                Button { app.open(.home) } label: {
                    HStack(spacing: 5) {
                        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 32, height: 32)
                        Text("Music").font(.system(size: 20, weight: .bold)).tracking(-0.6)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Home")
            }
            .fixedSize()
            .padding(.leading, 70)
            icon("Back", "chevron.left") { if app.isInNowPlaying { app.showsNowPlaying = false } else { app.path.removeLast() } }
                .disabled(app.path.isEmpty && !app.isInNowPlaying)
                .opacity(app.path.isEmpty && !app.isInNowPlaying ? 0 : 1)
            SiteSearchField().frame(maxWidth: 480)
            Spacer(minLength: 0)
            UpdateButton().fixedSize()
            icon("Settings", "gearshape") { app.openSettings() }
            ProfileButton(isCompact: true).fixedSize()
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .background(SiteColor.page)
        .overlay(alignment: .bottom) { SiteColor.line.frame(height: 1) }
    }

    private func icon(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 17)).frame(width: 36, height: 36).contentShape(.rect) }
            .buttonStyle(.plain)
            .help(title)
            .accessibilityLabel(title)
    }
}

private struct SiteSearchField: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @FocusState private var isFocused: Bool
    @State private var suggestions = SearchSuggestions()

    private var hasSuggestions: Bool { !suggestions.queries.isEmpty || !suggestions.items.isEmpty }

    var body: some View {
        @Bindable var app = app
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search songs, albums, artists, podcasts", text: $app.searchText)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit { submit(nil) }
                .onExitCommand { clear(); isFocused = false }
            if !app.searchText.isEmpty {
                Button("Clear", systemImage: "xmark") { app.searchText = ""; clear() }.labelStyle(.iconOnly).buttonStyle(.plain)
            }
        }
        .font(.system(size: 15))
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(isFocused ? SiteColor.bar : .white.opacity(0.1), in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.15)).allowsHitTesting(false) }
        .overlay(alignment: .topLeading) { if hasSuggestions { list.offset(y: 44) } }
        .onChange(of: app.isSearchFocused) { _, focused in isFocused = focused }
        .onChange(of: isFocused) { _, focused in
            app.isSearchFocused = focused
            // A click on a suggestion takes the focus first.
            if !focused { Task { try? await Task.sleep(for: .milliseconds(250)); if !isFocused { clear() } } }
        }
        .task(id: app.searchText) {
            guard isFocused, !app.searchText.isEmpty, app.searchText != app.submittedQuery else { return clear() }
            guard (try? await Task.sleep(for: .milliseconds(180))) != nil,
                  let result = try? await app.client.suggestions(for: app.searchText), !Task.isCancelled,
                  app.searchText != app.submittedQuery else { return }
            suggestions = result
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(suggestions.queries, id: \.self) { query in
                row { submit(query) } label: { Label(query, systemImage: "magnifyingglass").lineLimit(1) }
            }
            ForEach(suggestions.items, id: \.self) { item in
                row { choose(item) } label: { SuggestedItem(item: item) }
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(SiteColor.bar, in: .rect(cornerRadius: 8))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 6)
    }

    private func row(_ action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label().padding(.horizontal, 14).padding(.vertical, 7).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func clear() { suggestions = SearchSuggestions() }

    private func submit(_ query: String?) {
        clear()
        app.showsNowPlaying = false
        app.submitSearch(query)
        isFocused = false
    }

    private func choose(_ item: ShelfItem) {
        clear()
        isFocused = false
        switch item {
        case .track(let track): player.playRadio(from: track)
        case .card(let card): app.open(card.endpoint)
        }
    }
}

private struct SiteGuide: View {
    let isMini: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: isMini ? 4 : 2) {
                item("Home", "house", isOn: app.section == .home) { go(.home) }
                item("Explore", "safari", isOn: app.section == .explore) { go(.explore) }
                item("Library", "books.vertical", isOn: Section.library.contains(app.section)) { go(.playlists) }
                if !isMini, app.account.isSignedIn { playlists }
            }
            .padding(.horizontal, isMini ? 4 : 8)
            .padding(.vertical, 8)
        }
        .scrollIndicators(.never)
        .frame(width: isMini ? 72 : 240)
        .overlay(alignment: .trailing) { SiteColor.line.frame(width: 1) }
    }

    @ViewBuilder private var playlists: some View {
        SiteColor.line.frame(height: 1).padding(.horizontal, 12).padding(.vertical, 12)
        Button { app.newPlaylist() } label: {
            Label("New playlist", systemImage: "plus")
                .fontWeight(.medium)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(.white.opacity(0.1), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
        row("Liked Music", "Auto playlist", isOn: app.section == .likedSongs) { go(.likedSongs) }
        ForEach(app.playlists.cards, id: \.endpoint.id) { card in
            let id = PlaylistLibrary.id(of: card)
            row(app.playlists.title(of: card), card.subtitle, isOn: app.section == .playlist(id: id)) { go(.playlist(id: id)) }
                .contextMenu {
                    Button("Play") { app.player.play(playlistID: id) }
                    Button("Shuffle") { app.player.play(playlistID: id, shuffled: true) }
                }
        }
    }

    private func go(_ section: Section) {
        app.showsNowPlaying = false
        app.section = section
        app.path = []
    }

    private func item(_ title: String, _ symbol: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        let layout = isMini ? AnyLayout(VStackLayout(spacing: 5)) : AnyLayout(HStackLayout(spacing: 18))
        return Button(action: action) {
            layout {
                Image(systemName: symbol).symbolVariant(isOn ? .fill : .none).font(.system(size: 18)).frame(width: 24, height: 24)
                Text(title).font(.system(size: isMini ? 10 : 14, weight: isOn ? .semibold : .regular)).lineLimit(1)
                if !isMini { Spacer(minLength: 0) }
            }
            .padding(.horizontal, isMini ? 0 : 14)
            .frame(maxWidth: .infinity, minHeight: isMini ? 62 : 48)
            .background(.white.opacity(isOn ? 0.1 : 0), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func row(_ title: String, _ subtitle: String?, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium)).lineLimit(1)
                if let subtitle { Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1) }
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .background(.white.opacity(isOn ? 0.1 : 0), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Player

private struct SitePlayerBar: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 14) {
                button("Previous", "backward.end.fill", size: 17) { player.skipBack() }.disabled(!player.canSkip)
                Button { player.togglePlayback() } label: {
                    ZStack {
                        if player.isLoading { ProgressView().controlSize(.small) } else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 28))
                        }
                    }
                    .frame(width: 40, height: 40)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(player.isPlaying || player.isLoading ? "Pause" : "Play")
                button("Next", "forward.end.fill", size: 17) { player.skipForward() }.disabled(!player.canSkip)
                Text("\(TimeFormat.clock(player.time)) / \(TimeFormat.clock(player.duration ?? 0))")
                    .font(.system(size: 12).monospacedDigit()).foregroundStyle(.secondary).fixedSize()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let track = player.current { song(track).layoutPriority(1) }

            HStack(spacing: 8) {
                SkipAdButton()
                VolumeSlider().frame(width: 104)
                button("Repeat", player.queue.repeatMode == .one ? "repeat.1" : "repeat", isOn: player.queue.repeatMode != .off) { player.cycleRepeat() }
                button("Shuffle", "shuffle", isOn: player.queue.isShuffled) { player.toggleShuffle() }
                button(app.isInNowPlaying ? "Close player page" : "Open player page", app.isInNowPlaying ? "arrowtriangle.down.fill" : "arrowtriangle.up.fill", isOn: true) {
                    app.showsNowPlaying.toggle()
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .frame(height: 72)
        .background(SiteColor.bar)
        .overlay(alignment: .top) {
            let duration = player.duration ?? 0
            BarSlider(
                value: player.time, total: duration, label: "Position",
                spoken: "\(TimeFormat.clock(player.time)) of \(TimeFormat.clock(duration))", step: 10, fill: SiteColor.red
            ) { player.seek(to: $0) }
                .disabled(player.isAd || duration == 0)
                .offset(y: -6)
        }
        .animation(.smooth(duration: 0.35), value: app.isInNowPlaying)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Player")
    }

    private func song(_ track: Track) -> some View {
        HStack(spacing: 14) {
            Button { app.showsNowPlaying.toggle() } label: { ArtworkView(artwork: track.artwork, width: 40, height: 40, cornerRadius: 2) }
                .buttonStyle(.plain)
                .accessibilityLabel("Open player page")
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(track.title).font(.system(size: 15, weight: .medium)).lineLimit(1)
                    if track.isExplicit { ExplicitBadge() }
                }
                Group {
                    if case .failed(let reason) = player.status { Text(reason).lineLimit(1).help(reason) } else if player.isAd { AdStatus() } else {
                        HStack(spacing: 0) {
                            ArtistLinks(artists: track.artists)
                            if let album = track.album { Text(" • "); LinkText(album) }
                        }
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            }
            .frame(minWidth: 90, idealWidth: 220, maxWidth: 340, alignment: .leading)
            if !player.isAd {
                HStack(spacing: 4) {
                    DislikeButton(track: track)
                    LikeButton(track: track)
                    MoreButton { PlayerMenu(track: track) }
                }
                .font(.system(size: 16))
            }
        }
        .contentShape(.rect)
        .contextMenu { PlayerMenu(track: track) }
    }

    private func button(_ title: String, _ symbol: String, size: CGFloat = 15, isOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: size)).frame(width: 32, height: 36).contentShape(.rect) }
            .buttonStyle(.plain)
            .foregroundStyle(isOn || size > 15 ? .primary : .secondary)
            .help(title)
            .accessibilityLabel(title)
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// The picture on the left, with what's next, lyrics, and related music on the right.
private struct SitePlayerPage: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @AppStorage("nowPlayingVideo") private var showsVideo = false

    var body: some View {
        GeometryReader { geometry in
            let panel = min(max(geometry.size.width * 0.38, 330), 520)
            HStack(spacing: 32) {
                VStack(spacing: 18) {
                    if player.canShowVideo { switcher }
                    if let track = player.current { picture(track, in: CGSize(width: geometry.size.width - panel - 96, height: geometry.size.height - 110)) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                SidePanel().frame(width: panel).padding(.top, 16)
            }
            .padding(.horizontal, 32)
        }
        .background(SiteColor.page)
        .onExitCommand { app.showsNowPlaying = false }
    }

    private func picture(_ track: Track, in space: CGSize) -> some View {
        let isVideo = player.canShowVideo && showsVideo
        let ratio = isVideo ? 16 / 9 : max(track.artwork?.aspectRatio ?? 1, 1)
        let width = max(min(space.width, space.height * ratio), 80)
        return ArtworkView(artwork: track.artwork, width: width, height: width / ratio, cornerRadius: 6)
            .overlay { if isVideo { VideoSlot(player: player, isAd: player.isAd) } }
            .contextMenu { PlayerMenu(track: track) }
    }

    private var switcher: some View {
        HStack(spacing: 0) {
            ForEach([false, true], id: \.self) { video in
                Button { showsVideo = video } label: {
                    Text(video ? "Video" : "Song")
                        .fontWeight(.medium)
                        .foregroundStyle(showsVideo == video ? .primary : .secondary)
                        .frame(width: 78, height: 34)
                        .background(.white.opacity(showsVideo == video ? 0.18 : 0), in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(showsVideo == video ? .isSelected : [])
            }
        }
        .background(.white.opacity(0.08), in: .capsule)
    }
}
