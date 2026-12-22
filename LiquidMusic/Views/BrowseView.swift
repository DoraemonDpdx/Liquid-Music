import InnertubeKit
import SwiftUI

/// The root of a sidebar item.
struct SectionView: View {
    let section: Section
    @Environment(AppModel.self) private var app

    var body: some View {
        if section.needsSignIn, !app.account.isSignedIn {
            ContentUnavailableView {
                Label("Sign in to see \(section.title.lowercased())", systemImage: section.symbol)
            } description: {
                Text("Your YouTube Music library appears here once you’re signed in.")
            } actions: {
                Button("Sign In") { app.showsSignIn = true }.buttonStyle(.glassProminent).controlSize(.large)
            }
            .navigationTitle(section.title)
        } else if section == .settings {
            SettingsView()
        } else if section == .downloads {
            DownloadsView()
        } else if section == .themes {
            ThemesView()
        } else if let endpoint = section.endpoint {
            // A playlist's name comes with its page.
            BrowseView(endpoint: endpoint, title: Section.discover.contains(section) || Section.library.contains(section) ? section.title : nil)
                .id(app.account.isSignedIn)
        } else {
            SearchResultsView()
        }
    }
}

/// Any page the service returns, from Home to a single album.
struct BrowseView: View {
    let endpoint: BrowseEndpoint
    var title: String?

    @Environment(AppModel.self) private var app
    @State private var page: BrowsePage?
    @State private var error: (any Error)?
    @State private var attempt = 0
    /// A mood or kind, chosen from the row above the page.
    @State private var chip: PageChip?
    /// From the unfiltered page, so the row stays put.
    @State private var chips: [PageChip] = []
    @State private var countries: [String] = []
    @Environment(\.isSite) private var isSite
    @AppStorage("chartCountry") private var country = ""

    private var isCharts: Bool { endpoint.id == "FEmusic_charts" }

    private struct Request: Equatable { let attempt: Int; let revision: Int; let chip: String?; let country: String; let pages: Int }
    @State private var loaded: Request?

    var body: some View {
        let revision = app.playlists.revision(of: endpoint)
        Group {
            if let shown = page {
                PageView(page: Binding(get: { page ?? shown }, set: { page = $0 }), isAlbum: endpoint.kind == .album, link: endpoint.webURL, isHome: endpoint.id == "FEmusic_home")
            } else if let error {
                LoadFailedView(error: error) { attempt += 1 }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .safeAreaBar(edge: .top) {
            if !chips.isEmpty { chipRow }
            // That layout has no toolbar.
            if isSite, countries.count > 1 {
                GlassPicker(label: "Country", selection: $country, options: countries.map { ($0, Self.name(of: $0)) })
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
            }
        }
        .toolbar {
            if countries.count > 1 {
                ToolbarItem {
                    Picker("Country", selection: $country) {
                        ForEach(countries, id: \.self) { Text(Self.name(of: $0)).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .help("Country")
                }
            }
        }
        .navigationTitle(title ?? page?.header.map { app.playlists.current($0).title } ?? "")
        .task(id: Request(attempt: attempt, revision: revision, chip: chip?.title, country: isCharts ? country : "", pages: app.pageRevision)) {
            let request = Request(attempt: attempt, revision: revision, chip: chip?.title, country: isCharts ? country : "", pages: app.pageRevision)
            // Coming back to a page runs this again.
            guard page == nil || loaded != request else { return }
            // An edited playlist stays up while it reloads. A different mood is a different page.
            if loaded?.chip != request.chip || loaded?.country != request.country || loaded?.pages != request.pages { page = nil }
            error = nil
            do {
                let new = isCharts
                    ? try await app.client.charts(country: country.isEmpty ? nil : country)
                    : try await app.client.page(chip?.endpoint ?? endpoint)
                page = new
                loaded = request
                if chip == nil { chips = new.chips }
                if isCharts {
                    let named = new.countries.filter { $0 != "ZZ" }.sorted { Self.name(of: $0).localizedCompare(Self.name(of: $1)) == .orderedAscending }
                    countries = (new.countries.contains("ZZ") ? ["ZZ"] : []) + named
                    if let shown = new.country, shown != country {
                        loaded = Request(attempt: attempt, revision: revision, chip: nil, country: shown, pages: app.pageRevision)
                        country = shown
                    }
                }
            } catch where !error.isCancellation {
                self.error = error
            } catch {}
        }
    }

    private var chipRow: some View {
        GlassChips(label: "Moods", options: chips.map { ($0.title, $0.title) }, selection: chip?.title) { title in
            chip = chip?.title == title ? nil : chips.first { $0.title == title }
        }
        .contentMargins(.horizontal, 24, for: .scrollContent)
        .padding(.vertical, 10)
    }

    private static func name(of country: String) -> String {
        country == "ZZ" ? "Global" : Locale.current.localizedString(forRegionCode: country) ?? country
    }
}

private extension BrowseEndpoint {
    var webURL: URL? {
        id.hasPrefix("FE") ? nil : Card(title: "", subtitle: nil, artwork: nil, endpoint: self, playlistID: nil).webURL
    }
}

struct LoadFailedView: View {
    let error: any Error
    let retry: () -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        ContentUnavailableView {
            Label("Couldn’t load this page", systemImage: "wifi.exclamationmark")
        } description: {
            Text(error.localizedDescription)
        } actions: {
            if error as? InnertubeError == .signInRequired {
                Button("Sign In") { app.showsSignIn = true }.buttonStyle(.glassProminent)
            }
            Button("Try Again", action: retry).buttonStyle(.glass).tint(nil)
        }
    }
}

struct PageView: View {
    @Binding var page: BrowsePage
    var isAlbum = false
    var inSearch = false
    var link: URL?
    var isHome = false
    /// In the side panel.
    var isNarrow = false
    @Environment(AppModel.self) private var app
    @Environment(\.isSite) private var isSite

    /// Headers with something to show. Titles alone are already in the toolbar.
    private var header: PageHeader? {
        page.header.flatMap { $0.artwork != nil || $0.playlistID != nil ? app.playlists.current($0) : nil }
    }

    var body: some View {
        if isSite, let header, header.channelID == nil {
            // An album or playlist keeps its cover beside its songs.
            GeometryReader { geometry in
                if geometry.size.width > 740 {
                    HStack(spacing: 0) {
                        ScrollView { PageHeaderView(header: header, page: page, link: link).padding(.vertical, 28) }
                            .scrollIndicators(.never)
                            .frame(width: min(geometry.size.width * 0.38, 400))
                        shelves(under: nil)
                    }
                } else {
                    shelves(under: header)
                }
            }
        } else {
            shelves(under: header)
        }
    }

    private func shelves(under header: PageHeader?) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: isSite ? 44 : 32) {
                if isHome, !isSite { Greeting() }
                if let header { PageHeaderView(header: header, page: page, link: link) }
                if page.shelves.isEmpty {
                    ContentUnavailableView(inSearch ? "No results" : "Nothing here yet", systemImage: "music.note")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                }
                ForEach($page.shelves) { $shelf in
                    ShelfView(shelf: $shelf, isAlbum: isAlbum, inSearch: inSearch, isNarrow: isNarrow, editablePlaylistID: self.header?.editable == nil ? nil : self.header?.playlistID)
                }
                if let token = page.continuation {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .task(id: token) { await loadMore(token) }
                }
            }
            .padding(.vertical, 20)
        }
    }

    private func loadMore(_ token: String) async {
        do {
            let next = try await app.client.morePage(token)
            guard page.continuation == token else { return }
            // Shelf identifiers restart with every response.
            var updated = page
            let offset = updated.shelves.count
            updated.shelves += next.shelves.enumerated().map { $1.renumbered(offset + $0) }
            updated.continuation = next.continuation
            page = updated
        } catch where !error.isCancellation {
            page.continuation = nil
        } catch {}
    }
}

struct PageHeaderView: View {
    let header: PageHeader
    let page: BrowsePage
    let link: URL?
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @State private var showsDescription = false
    @State private var confirmsDelete = false

    private var isArtist: Bool { header.channelID != nil }

    @Environment(\.isSite) private var isSite

    var body: some View {
        if !isSite { glassHeader } else if isArtist { siteArtist } else { siteHeader }
    }

    /// The website's column: everything centred under the cover.
    private var siteHeader: some View {
        VStack(spacing: 12) {
            if let byline = header.byline { LinkText(byline).fontWeight(.medium) }
            ArtworkView(artwork: header.artwork, width: 264, height: 264, cornerRadius: 4)
            Text(header.title).font(.system(size: 28, weight: .bold)).multilineTextAlignment(.center).lineLimit(4).textSelection(.enabled)
            VStack(spacing: 2) {
                if let subtitle = header.subtitle { Text(subtitle) }
                if let detail = header.detail { Text(detail) }
            }
            .foregroundStyle(.secondary)
            if let description = header.description { Text(description).font(.callout).foregroundStyle(.secondary).lineLimit(3).multilineTextAlignment(.center) }
            VStack(spacing: 14) {
                Button("Play", systemImage: "play.fill") { play(shuffled: false) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(SiteCircleStyle(size: 64, isProminent: true))
                    .disabled(hasNothingToPlay)
                HStack(spacing: 10) { secondaryActions }.labelStyle(.iconOnly).buttonStyle(SiteCircleStyle(size: 40))
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
    }

    /// The website's artist page: a wide picture that fades into the page.
    private var siteArtist: some View {
        GeometryReader { geometry in
            ArtworkView(artwork: header.artwork, width: geometry.size.width, height: 380, cornerRadius: 0)
                .overlay { LinearGradient(colors: [.clear, SiteColor.page.opacity(0.4), SiteColor.page], startPoint: .top, endPoint: .bottom) }
        }
        .frame(height: 380)
        .overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 12) {
                Text(header.title).font(.system(size: 45, weight: .heavy)).lineLimit(2)
                if let detail = header.detail { Text(detail).foregroundStyle(.secondary) }
                if let description = header.description { Text(description).lineLimit(3).foregroundStyle(.secondary).frame(maxWidth: 560, alignment: .leading) }
                HStack(spacing: 10) {
                    Button("Play", systemImage: "play.fill") { play(shuffled: false) }.buttonStyle(SitePillStyle(isProminent: true)).disabled(hasNothingToPlay)
                    secondaryActions.buttonStyle(SitePillStyle())
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(.top, -20)
    }

    private var glassHeader: some View {
        HStack(alignment: .bottom, spacing: 24) {
            ArtworkView(artwork: header.artwork, width: 208, height: 208, cornerRadius: 12, isRound: isArtist)
                .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
            VStack(alignment: .leading, spacing: 6) {
                if let subtitle = header.subtitle {
                    Text(subtitle).font(.callout).foregroundStyle(.secondary)
                }
                Text(header.title)
                    .font(.largeTitle.bold())
                    .lineLimit(3)
                    .textSelection(.enabled)
                if let byline = header.byline { LinkText(byline).font(.title3) }
                if let detail = header.detail {
                    Text(detail).font(.callout).foregroundStyle(.secondary)
                }
                if let description = header.description {
                    Button { showsDescription = true } label: {
                        Text(description).lineLimit(2).multilineTextAlignment(.leading)
                    }
                    .buttonStyle(.plain)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 560, alignment: .leading)
                    .popover(isPresented: $showsDescription) {
                        ScrollView {
                            Text(description).textSelection(.enabled).padding(20)
                        }
                        .frame(width: 420, height: 320)
                    }
                }
                actions.padding(.top, 10)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 24)
    }

    private var actions: some View {
        GlassEffectContainer(spacing: 4) {
            HStack(spacing: 10) {
                Button { play(shuffled: false) } label: {
                    Label("Play", systemImage: "play.fill").padding(.horizontal, 8)
                }
                .buttonStyle(.glassProminent)
                .disabled(hasNothingToPlay)
                Group { secondaryActions }.buttonStyle(.glass).tint(nil)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    @ViewBuilder private var secondaryActions: some View {
        Button { play(shuffled: true) } label: {
            Label("Shuffle", systemImage: "shuffle").padding(.horizontal, 4)
        }
        .disabled(hasNothingToPlay)
        if let id = header.mixID {
            Button { player.play(playlistID: id) } label: {
                Label("Mix", systemImage: "dot.radiowaves.left.and.right").padding(.horizontal, 4)
            }
            .help("Play this artist with similar ones")
        }
        if let details = header.editable, let id = header.playlistID {
            editActions(details, id: id)
        } else if header.playlistID != "LM" {
            let saved = app.isSaved(header)
            Button { app.toggleSaved(header) } label: {
                Label(
                    isArtist ? (saved ? "Subscribed" : "Subscribe") : (saved ? "In Library" : "Add to Library"),
                    systemImage: saved ? "checkmark" : "plus"
                )
                .contentTransition(.symbolEffect(.replace))
            }
        }
        if !isArtist, !page.tracks.isEmpty { DownloadAllButton(tracks: page.tracks) }
        GlassMenuButton(title: "More", systemImage: "ellipsis") { TracksMenu(tracks: isArtist ? [] : page.tracks, link: link) }
    }

    private var hasNothingToPlay: Bool {
        page.tracks.isEmpty && (header.playlistID == nil || header.editable != nil)
    }

    @ViewBuilder private func editActions(_ details: PlaylistDetails, id: String) -> some View {
        Button { app.playlistSheet = .edit(id: id, details) } label: {
            Label("Edit", systemImage: "pencil").padding(.horizontal, 4)
        }
        Button { app.playlistSheet = .invite(id: id, details, isCollaborative: header.isCollaborative) } label: {
            Label("Collaborate", systemImage: header.isCollaborative ? "person.2" : "person.badge.plus").padding(.horizontal, 4)
        }
        .help("Invite people to add songs")
        Button { confirmsDelete = true } label: {
            Label("Delete", systemImage: "trash").labelStyle(.iconOnly)
        }
        .help("Delete Playlist")
        .confirmationDialog("Delete “\(header.title)”?", isPresented: $confirmsDelete) {
            Button("Delete Playlist", role: .destructive) { app.deletePlaylist(id) }
        } message: {
            Text("This removes it from your YouTube Music account and can’t be undone.")
        }
    }

    private func play(shuffled: Bool) {
        // Prefer the tracks on screen. Longer lists and artists need the service's own queue.
        let hasMore = page.shelves.contains { $0.layout == .list && $0.continuation != nil }
        if !isArtist, !hasMore, !page.tracks.isEmpty {
            player.play(page.tracks, shuffled: shuffled)
        } else if let id = header.playlistID {
            player.play(playlistID: id, shuffled: shuffled)
        } else {
            player.play(page.tracks, shuffled: shuffled)
        }
    }
}

