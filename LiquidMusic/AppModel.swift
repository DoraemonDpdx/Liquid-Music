import InnertubeKit
import Observation
import SwiftUI

enum Section: Hashable, Identifiable {
    case home, explore, newReleases, charts, moods, podcasts, themes, search, settings
    case likedSongs, songs, playlists, albums, artists, subscriptions, shows, history, downloads
    case playlist(id: String)

    var id: Self { self }
    static let discover: [Section] = [.home, .explore, .newReleases, .charts, .moods, .podcasts, .themes]
    static let library: [Section] = [.likedSongs, .songs, .playlists, .albums, .artists, .subscriptions, .shows, .history, .downloads]

    var title: String {
        switch self {
        case .home: "Home"
        case .explore: "Explore"
        case .newReleases: "New Releases"
        case .charts: "Charts"
        case .moods: "Moods & Genres"
        case .podcasts: "Podcasts"
        case .songs: "Songs"
        case .subscriptions: "Subscriptions"
        case .shows: "Saved Podcasts"
        case .themes: "Lyrics Themes"
        case .search: "Search"
        case .likedSongs: "Liked Songs"
        case .playlists: "Playlists"
        case .albums: "Albums"
        case .artists: "Artists"
        case .history: "History"
        case .downloads: "Downloads"
        case .settings: "Settings"
        case .playlist: "Playlist"
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .explore: "safari"
        case .newReleases: "sparkles"
        case .charts: "chart.bar"
        case .moods: "theatermasks"
        case .podcasts: "mic"
        case .songs: "music.note"
        case .subscriptions: "person.2"
        case .shows: "bookmark"
        case .themes: "paintpalette"
        case .search: "magnifyingglass"
        case .likedSongs: "heart"
        case .playlists: "music.note.list"
        case .albums: "square.stack"
        case .artists: "music.microphone"
        case .history: "clock"
        case .downloads: "arrow.down.circle"
        case .settings: "gearshape"
        case .playlist: "music.note.list"
        }
    }

    /// `nil` for pages that aren't browsed.
    var endpoint: BrowseEndpoint? {
        switch self {
        case .home: BrowseEndpoint(id: "FEmusic_home")
        case .explore: BrowseEndpoint(id: "FEmusic_explore")
        case .newReleases: BrowseEndpoint(id: "FEmusic_new_releases")
        case .charts: BrowseEndpoint(id: "FEmusic_charts")
        case .moods: BrowseEndpoint(id: "FEmusic_moods_and_genres")
        case .podcasts: BrowseEndpoint(id: "FEmusic_non_music_audio")
        case .songs: BrowseEndpoint(id: "FEmusic_liked_videos")
        case .subscriptions: BrowseEndpoint(id: "FEmusic_library_corpus_artists")
        case .shows: BrowseEndpoint(id: "FEmusic_library_non_music_audio_list")
        case .themes, .search, .settings, .downloads: nil
        case .likedSongs: BrowseEndpoint(id: "VLLM", kind: .playlist)
        case .playlists: BrowseEndpoint(id: "FEmusic_liked_playlists")
        case .albums: BrowseEndpoint(id: "FEmusic_liked_albums")
        case .artists: BrowseEndpoint(id: "FEmusic_library_corpus_track_artists")
        case .history: BrowseEndpoint(id: "FEmusic_history")
        case .playlist(let id): PlaylistLibrary.endpoint(for: id)
        }
    }

    var needsSignIn: Bool {
        switch self {
        case .playlist: true
        // They are on this Mac, whoever is signed in.
        case .downloads: false
        default: Self.library.contains(self)
        }
    }
}

@Observable
final class AppModel {
    enum Panel: String, CaseIterable { case queue, lyrics, related, comments }

    let account = Account()
    let client: InnertubeClient
    let player: Player
    let playlists: PlaylistLibrary
    let lyrics: LyricsFinder
    let themes = ThemeLibrary()
    let downloads = DownloadLibrary()

    /// Where the app opens.
    static let startPageKey = "startPage"
    static let startPages: [Section] = [.home, .explore, .newReleases, .charts, .podcasts, .likedSongs, .playlists, .downloads]

    var section: Section = startPages.first { $0.title == UserDefaults.standard.string(forKey: startPageKey) } ?? .home {
        didSet { if section != oldValue { path = [] } }
    }
    var path: [BrowseEndpoint] = []
    var panel: Panel?
    var showsNowPlaying = false
    var showsSignIn = false
    var playlistSheet: PlaylistSheet?
    var infoSheet: InfoSheet?
    var showsWhatsNew = false
    /// Pages load again when it changes.
    private(set) var pageRevision = 0
    var notice: String?
    /// Waiting for the listener to read what downloading is for, once.
    var downloadsToConfirm: [Track]?

    var searchText = ""
    private(set) var submittedQuery = ""
    /// The kind of result and the place shown, or `nil` for the service's own choice.
    var searchFilter: SearchOption?
    var searchPlace: SearchOption?
    var isSearchFocused = false

    /// Changes made here win over what older pages reported.
    private var ratings: [String: Rating] = [:]
    private var saves: [String: Bool] = [:]

    init() {
        client = InnertubeClient(
            region: UserDefaults.standard.string(forKey: Self.regionKey), isRestricted: UserDefaults.standard.bool(forKey: Self.restrictedKey),
            credentials: { await Account.credentials() }
        )
        player = Player(client: client)
        playlists = PlaylistLibrary(client: client)
        lyrics = LyricsFinder(client: client)
        playlists.onError = { [weak self] in self?.notice = $0.localizedDescription }
        player.savedFile = { [downloads] track in
            UserDefaults.standard.object(forKey: DownloadLibrary.playsKey) as? Bool ?? true ? downloads.file(for: track) : nil
        }
        account.onChange = { [weak self] in self?.sessionChanged() }
    }

    // MARK: Choices YouTube Music leaves to each app

    static let restrictedKey = "restrictedMode"
    static let regionKey = "contentRegion"

    func applyPreferences() {
        let region = UserDefaults.standard.string(forKey: Self.regionKey)
        let isRestricted = UserDefaults.standard.bool(forKey: Self.restrictedKey)
        Task {
            await client.setPreferences(region: region, isRestricted: isRestricted)
            // YouTube remembers the old place with the visitor.
            await client.resetVisitor()
            pageRevision += 1
        }
    }

    private func sessionChanged() {
        ratings = [:]
        saves = [:]
        player.sessionChanged()
        if case .playlist = section { section = .home }
        Task {
            await client.resetVisitor()
            playlists.reset(isSignedIn: account.isSignedIn)
            await account.loadProfile(from: client)
        }
    }

    // MARK: Navigation

    var isInNowPlaying: Bool { showsNowPlaying && player.current != nil }
    var isInSettings: Bool { section == .settings && path.isEmpty }
    /// The mini player stays put everywhere else, with or without music.
    var showsMiniPlayer: Bool { !isInNowPlaying && !isInSettings }

    func openSettings() {
        showsNowPlaying = false
        section = .settings
        path = []
    }

    func open(_ endpoint: BrowseEndpoint) {
        showsNowPlaying = false
        if path.last != endpoint { path.append(endpoint) }
    }

    func open(_ link: MusicLink) {
        switch link {
        case .video(let id, let playlistID): player.play(videoID: id, playlistID: playlistID)
        case .page(let endpoint): open(endpoint)
        case .search(let query): submitSearch(query)
        case .invite(let invite): joinPlaylist(link: invite.url.absoluteString)
        case .home:
            showsNowPlaying = false
            section = .home
            path = []
        }
    }

    func togglePanel(_ target: Panel) { panel = panel == target ? nil : target }

    func focusSearch() {
        showsNowPlaying = false
        isSearchFocused = true
    }

    func submitSearch(_ query: String? = nil) {
        let text = (query ?? searchText).trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        if let link = URL(string: text).flatMap({ MusicLink($0) }) {
            searchText = ""
            isSearchFocused = false
            open(link)
            return
        }
        searchText = text
        submittedQuery = text
        searchFilter = nil
        searchPlace = nil
        isSearchFocused = false
        section = .search
        path = []
    }

    // MARK: Playlists

    func newPlaylist(adding tracks: [Track] = []) { present(.create(adding: tracks)) }
    func addToPlaylist(_ track: Track) { present(.add(track)) }
    func joinPlaylist(link: String = "") { present(.join(link: link)) }

    private func present(_ sheet: PlaylistSheet) {
        if account.isSignedIn { playlistSheet = sheet } else { showsSignIn = true }
    }

    func deletePlaylist(_ id: String) {
        Task {
            do {
                try await playlists.delete(id)
                let endpoint = PlaylistLibrary.endpoint(for: id)
                path.removeAll { $0.id == endpoint.id }
                if section == .playlist(id: id) { section = .playlists }
            } catch {
                notice = error.localizedDescription
            }
        }
    }

    // MARK: Downloads

    func download(_ tracks: [Track]) {
        if UserDefaults.standard.bool(forKey: DownloadLibrary.acceptedKey) {
            downloads.download(tracks)
        } else {
            downloadsToConfirm = tracks
        }
    }

    func confirmDownloads() {
        UserDefaults.standard.set(true, forKey: DownloadLibrary.acceptedKey)
        if let tracks = downloadsToConfirm { downloads.download(tracks) }
        downloadsToConfirm = nil
    }

    func removeDownload(_ track: Track) {
        do { try downloads.remove(track) } catch { notice = error.localizedDescription }
    }

    // MARK: Library

    func rating(of track: Track) -> Rating {
        ratings[track.videoID] ?? (track.isLiked ? .liked : track.isDisliked ? .disliked : .none)
    }

    func isLiked(_ track: Track) -> Bool { rating(of: track) == .liked }
    func isDisliked(_ track: Track) -> Bool { rating(of: track) == .disliked }

    func toggleLike(_ track: Track) { rate(track, isLiked(track) ? .none : .liked) }
    func toggleDislike(_ track: Track) { rate(track, isDisliked(track) ? .none : .disliked) }

    private func rate(_ track: Track, _ rating: Rating) {
        change(\.ratings, track.videoID, to: rating) { [client] in try await client.rate(rating, videoID: track.videoID) }
    }

    func isSaved(_ header: PageHeader) -> Bool {
        (header.channelID ?? header.playlistID).flatMap { saves[$0] } ?? header.isSaved
    }

    func toggleSaved(_ header: PageHeader) {
        let saved = !isSaved(header)
        if let id = header.channelID {
            change(\.saves, id, to: saved) { [client] in try await client.setSubscribed(saved, channelID: id) }
        } else if let id = header.playlistID {
            change(\.saves, id, to: saved) { [client] in try await client.setSaved(saved, playlistID: id) }
        }
    }

    /// Shows the change at once, and takes it back if the server refuses.
    private func change<Value>(
        _ store: ReferenceWritableKeyPath<AppModel, [String: Value]>, _ id: String, to value: Value,
        request: @escaping () async throws -> Void
    ) {
        guard account.isSignedIn else {
            showsSignIn = true
            return
        }
        let previous = self[keyPath: store][id]
        self[keyPath: store][id] = value
        Task {
            do {
                try await request()
            } catch {
                self[keyPath: store][id] = previous
                notice = error.localizedDescription
            }
        }
    }
}
