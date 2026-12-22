import InnertubeKit
import Observation

enum PlaylistSheet: Identifiable {
    case create(adding: [Track])
    case edit(id: String, PlaylistDetails)
    case add(Track)
    case invite(id: String, PlaylistDetails, isCollaborative: Bool)
    case join(link: String)

    var id: String {
        switch self {
        case .create: "create"
        case .edit(let id, _): "edit-" + id
        case .add(let track): "add-" + track.videoID
        case .invite(let id, _, _): "invite-" + id
        case .join: "join"
        }
    }
}

/// The user's playlists, and every change to them.
@Observable
final class PlaylistLibrary {
    private static let listEndpoint = "FEmusic_liked_playlists"
    /// Liked songs and saved episodes have fixed identifiers and can't be edited.
    private static let builtIn: Set = ["VLLM", "VLSE"]

    private(set) var cards: [Card] = []
    /// Goes up when a page's contents changed elsewhere and it should load again.
    private var revisions: [String: Int] = [:]
    /// Edits made here win over what already loaded pages say.
    private var edited: [String: PlaylistDetails] = [:]

    @ObservationIgnored var onError: (any Error) -> Void = { _ in }
    @ObservationIgnored private let client: InnertubeClient
    @ObservationIgnored private var loading: Task<Void, Never>?
    @ObservationIgnored private var lastEdit: Task<Void, Never>?

    init(client: InnertubeClient) { self.client = client }

    static func endpoint(for id: String) -> BrowseEndpoint { BrowseEndpoint(id: "VL" + id, kind: .playlist) }

    func revision(of endpoint: BrowseEndpoint) -> Int { revisions[endpoint.id] ?? 0 }

    func title(of card: Card) -> String { edited[Self.id(of: card)]?.title ?? card.title }

    static func id(of card: Card) -> String { String(card.endpoint.id.dropFirst(2)) }

    /// The header with any edit made since it was loaded.
    func current(_ header: PageHeader) -> PageHeader {
        guard header.editable != nil, let details = header.playlistID.flatMap({ edited[$0] }) else { return header }
        var updated = header
        updated.title = details.title
        updated.description = details.description.isEmpty ? nil : details.description
        updated.editable = details
        return updated
    }

    // MARK: Loading

    /// Starts over for whoever is signed in now.
    func reset(isSignedIn: Bool) {
        loading?.cancel()
        cards = []
        edited = [:]
        guard isSignedIn else { return }
        loading = Task {
            guard let page = try? await client.page(BrowseEndpoint(id: Self.listEndpoint)) else { return }
            var items = page.shelves.flatMap(\.items)
            var token = page.shelves.lazy.compactMap(\.continuation).first
            while let next = token, !Task.isCancelled, let more = try? await client.moreItems(next), !more.items.isEmpty {
                items += more.items
                token = more.continuation
            }
            guard !Task.isCancelled else { return }
            let loaded = items.compactMap { item -> Card? in
                guard case .card(let card) = item, card.endpoint.id.hasPrefix("VL"), !Self.builtIn.contains(card.endpoint.id) else { return nil }
                return card
            }
            // Anything created while this was loading stays on top.
            let known = Set(loaded.map(\.endpoint.id))
            cards = cards.filter { !known.contains($0.endpoint.id) } + loaded
        }
    }

    // MARK: Changes

    /// Returns the new playlist's identifier.
    func create(_ details: PlaylistDetails, adding tracks: [Track]) async throws -> String {
        let id = try await client.createPlaylist(details, videoIDs: tracks.map(\.videoID))
        cards.insert(Card(
            title: details.title, subtitle: nil, artwork: tracks.first?.artwork,
            endpoint: Self.endpoint(for: id), playlistID: id
        ), at: 0)
        reload(Self.listEndpoint)
        return id
    }

    func update(_ details: PlaylistDetails, id: String) async throws {
        try await client.update(details, playlistID: id)
        edited[id] = details
        reload(Self.listEndpoint)
    }

    /// Others can't open a private playlist, so it has to be shared by link first.
    func invite(to id: String, details: PlaylistDetails) async throws -> PlaylistInvite {
        if details.privacy == .private {
            var shared = details
            shared.privacy = .unlisted
            try await update(shared, id: id)
        }
        let invite = try await client.invite(toPlaylist: id)
        reload(Self.endpoint(for: id).id)
        return invite
    }

    func stopCollaboration(on id: String) async throws {
        try await client.stopCollaboration(onPlaylist: id)
        reload(Self.endpoint(for: id).id)
    }

    func join(_ invite: PlaylistInvite) async throws {
        try await client.join(invite)
        reload(Self.listEndpoint)
        reset(isSignedIn: true)
    }

    func delete(_ id: String) async throws {
        try await client.deletePlaylist(id)
        cards.removeAll { Self.id(of: $0) == id }
        reload(Self.listEndpoint)
    }

    func add(_ track: Track, to id: String) async throws {
        try await client.add(videoID: track.videoID, toPlaylist: id)
        reload(Self.endpoint(for: id).id)
    }

    /// The page has already removed the row. If the service refuses, the page loads again.
    func remove(_ track: Track, from id: String) {
        guard let itemID = track.playlistItemID else { return }
        enqueue(id) { [client] in try await client.remove(videoID: track.videoID, itemID: itemID, fromPlaylist: id) }
    }

    func move(_ track: Track, before successor: Track?, in id: String) {
        guard let itemID = track.playlistItemID else { return }
        enqueue(id) { [client] in try await client.move(itemID: itemID, before: successor?.playlistItemID, inPlaylist: id) }
    }

    /// Order matters when rows move in quick succession, so edits go out one at a time.
    private func enqueue(_ id: String, _ edit: @escaping () async throws -> Void) {
        let previous = lastEdit
        lastEdit = Task {
            await previous?.value
            do {
                try await edit()
            } catch {
                onError(error)
                reload(Self.endpoint(for: id).id)
            }
        }
    }

    private func reload(_ endpointID: String) { revisions[endpointID, default: 0] += 1 }
}
