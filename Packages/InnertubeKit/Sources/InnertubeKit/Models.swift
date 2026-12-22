import Foundation

/// Addresses any page YouTube Music can render: album, artist, playlist, mood, library section…
public struct BrowseEndpoint: Hashable, Sendable, Codable {
    public enum Kind: String, Sendable, Codable { case album, artist, playlist, other }

    public let id: String
    public let params: String?
    public let kind: Kind

    public init(id: String, params: String? = nil, kind: Kind = .other) {
        self.id = id
        self.params = params
        self.kind = kind
    }
}

public struct Artwork: Hashable, Sendable, Codable {
    public let url: URL
    /// Width divided by height. Music videos are 16:9, album art is square.
    public let aspectRatio: Double

    public init(url: URL, aspectRatio: Double) {
        self.url = url
        self.aspectRatio = aspectRatio
    }

    /// Google's image servers take the size in the URL suffix. Other hosts are returned as they are, except YouTube's.
    public func url(pixels: Int) -> URL {
        let string = url.absoluteString
        // Video pictures come in fixed sizes, and lists link the small ones.
        if pixels > 340, url.host()?.hasSuffix("ytimg.com") == true, url.pathComponents.count > 2, url.pathComponents[1] == "vi" {
            return URL(string: "https://i.ytimg.com/vi/\(url.pathComponents[2])/hq720.jpg") ?? url
        }
        guard let host = url.host(), host.hasSuffix("googleusercontent.com") || host.hasSuffix("ggpht.com"),
              let suffix = string.range(of: "=", options: .backwards) else { return url }
        let height = Int((Double(pixels) / max(aspectRatio, 0.1)).rounded())
        return URL(string: string[..<suffix.lowerBound] + "=w\(pixels)-h\(height)-p-l90-rj") ?? url
    }
}

/// A piece of text that may lead to a page, such as an artist's name.
public struct LinkedText: Hashable, Sendable, Codable {
    public let text: String
    public let endpoint: BrowseEndpoint?

    public init(text: String, endpoint: BrowseEndpoint? = nil) {
        self.text = text
        self.endpoint = endpoint
    }
}

public struct Track: Hashable, Sendable, Codable {
    public let videoID: String
    public let title: String
    public var artists: [LinkedText]
    public var album: LinkedText?
    public var duration: TimeInterval?
    public var artwork: Artwork?
    public var isExplicit: Bool
    public var isPlayable: Bool
    public var isLiked: Bool
    public var isDisliked: Bool
    /// "1.2B plays", when the list reports it.
    public var playCount: String?
    /// "Song", "Video", or "Episode", in mixed lists.
    public var kind: String?
    /// This entry's place in an editable playlist, which may hold the same song twice.
    public var playlistItemID: String?

    public init(
        videoID: String, title: String, artists: [LinkedText] = [], album: LinkedText? = nil,
        duration: TimeInterval? = nil, artwork: Artwork? = nil, isExplicit: Bool = false,
        isPlayable: Bool = true, isLiked: Bool = false, isDisliked: Bool = false, playCount: String? = nil,
        kind: String? = nil, playlistItemID: String? = nil
    ) {
        self.videoID = videoID
        self.title = title
        self.artists = artists
        self.album = album
        self.duration = duration
        self.artwork = artwork
        self.isExplicit = isExplicit
        self.isPlayable = isPlayable
        self.isLiked = isLiked
        self.isDisliked = isDisliked
        self.playCount = playCount
        self.kind = kind
        self.playlistItemID = playlistItemID
    }

    /// Music videos are wide, and songs have square covers.
    public var hasVideo: Bool { (artwork?.aspectRatio ?? 1) > 1.3 }

    public var artistLine: String { artists.map(\.text).joined(separator: ", ") }

    public var webURL: URL {
        URL(string: "https://music.youtube.com")!.appending(path: "watch")
            .appending(queryItems: [URLQueryItem(name: "v", value: videoID)])
    }

    /// A link that opens the video at a moment. YouTube Music's own links can't.
    public func webURL(at time: TimeInterval) -> URL {
        URL(string: "https://youtu.be")!.appending(path: videoID)
            .appending(queryItems: [URLQueryItem(name: "t", value: String(Int(time)))])
    }
}

/// An album, artist, playlist, or mood shown as a tile.
public struct Card: Hashable, Sendable {
    public let title: String
    public let subtitle: String?
    public let artwork: Artwork?
    public let endpoint: BrowseEndpoint
    /// What to play when the tile's play button is pressed.
    public let playlistID: String?
    /// An artist's songs in random order, and that artist mixed with similar ones. Only top results have these.
    public let shuffleID: String?
    public let mixID: String?

    public init(
        title: String, subtitle: String?, artwork: Artwork?, endpoint: BrowseEndpoint, playlistID: String?,
        shuffleID: String? = nil, mixID: String? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.artwork = artwork
        self.endpoint = endpoint
        self.playlistID = playlistID
        self.shuffleID = shuffleID
        self.mixID = mixID
    }

    public var webURL: URL {
        let site = URL(string: "https://music.youtube.com")!
        if endpoint.id.hasPrefix("VL") {
            return site.appending(path: "playlist").appending(queryItems: [URLQueryItem(name: "list", value: String(endpoint.id.dropFirst(2)))])
        }
        return site.appending(path: endpoint.id.hasPrefix("UC") ? "channel" : "browse").appending(path: endpoint.id)
    }
}

public enum ShelfItem: Hashable, Sendable {
    case track(Track)
    case card(Card)
}

public struct Shelf: Identifiable, Hashable, Sendable {
    public enum Layout: Sendable { case carousel, grid, list, topResult }

    public let id: String
    public let title: String?
    public let strapline: String?
    public let layout: Layout
    public var items: [ShelfItem]
    /// "Show all" target.
    public let more: BrowseEndpoint?
    public var continuation: String?

    public init(
        id: String, title: String?, strapline: String?, layout: Layout,
        items: [ShelfItem], more: BrowseEndpoint?, continuation: String?
    ) {
        self.id = id
        self.title = title
        self.strapline = strapline
        self.layout = layout
        self.items = items
        self.more = more
        self.continuation = continuation
    }

    public var tracks: [Track] {
        items.compactMap { if case .track(let track) = $0 { track } else { nil } }
    }

    public var cards: [Card] {
        items.compactMap { if case .card(let card) = $0 { card } else { nil } }
    }
}

public enum PlaylistPrivacy: String, CaseIterable, Sendable {
    case `private` = "PRIVATE", unlisted = "UNLISTED", `public` = "PUBLIC"
}

/// The parts of a playlist its owner can change.
public struct PlaylistDetails: Hashable, Sendable {
    public var title: String
    public var description: String
    public var privacy: PlaylistPrivacy

    public init(title: String = "", description: String = "", privacy: PlaylistPrivacy = .private) {
        self.title = title
        self.description = description
        self.privacy = privacy
    }
}

/// One of the user's playlists that a song can go into.
public struct PlaylistOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let artwork: Artwork?
}

public struct PageHeader: Hashable, Sendable {
    public var title: String
    /// "Album • 2013"
    public let subtitle: String?
    /// "13 songs • 1 hour, 14 minutes", or an artist's audience.
    public let detail: String?
    public var description: String?
    public let byline: LinkedText?
    public let artwork: Artwork?
    /// The playlist behind this page, used for play-all, radio, and saving to the library.
    public var playlistID: String?
    /// An artist's songs mixed with similar ones.
    public var mixID: String?
    /// Artist channel, when the page can be subscribed to.
    public let channelID: String?
    public let isSaved: Bool
    /// Set only on playlists the signed-in user can edit.
    public var editable: PlaylistDetails?
    /// Whether other people can change this playlist too.
    public var isCollaborative = false
}

/// A link that lets whoever opens it add songs to a playlist.
public struct PlaylistInvite: Hashable, Sendable {
    public let url: URL
    public let playlistID: String
    let token: String

    /// `nil` when the text isn't an invite to a YouTube playlist.
    public init?(_ text: String) {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)), url.scheme == "https",
              let host = url.host(), host == "youtube.com" || host.hasSuffix(".youtube.com"),
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let id = items.first(where: { $0.name == "list" })?.value, !id.isEmpty,
              let token = items.first(where: { $0.name == "jct" })?.value, !token.isEmpty
        else { return nil }
        self.url = url
        playlistID = id
        self.token = token
    }
}

/// A way to narrow a page, such as Home's moods or the library's kinds.
public struct PageChip: Hashable, Sendable {
    public let title: String
    public let endpoint: BrowseEndpoint
    public let isSelected: Bool
}

public struct BrowsePage: Sendable {
    public var header: PageHeader?
    public var shelves: [Shelf]
    /// Loads further shelves.
    public var continuation: String?
    public var chips: [PageChip]
    /// Region codes a chart can show, with the one shown now. "ZZ" is the whole world.
    public var countries: [String] = []
    public var country: String?

    public init(header: PageHeader? = nil, shelves: [Shelf] = [], continuation: String? = nil, chips: [PageChip] = []) {
        self.chips = chips
        self.header = header
        self.shelves = shelves
        self.continuation = continuation
    }

    public var tracks: [Track] { shelves.filter { $0.layout == .list }.flatMap(\.tracks) }
}

public struct ShelfContinuation: Sendable {
    public let items: [ShelfItem]
    public let continuation: String?
}

public struct WatchQueue: Sendable {
    public let tracks: [Track]
    public let continuation: String?
    public let lyricsID: String?
    public let relatedID: String?
    /// Opens the comments. `nil` where they're turned off.
    public var commentsToken: String?
    /// Ways to steer a radio: "Popular", "Discover"…
    public var tunings: [RadioTuning] = []
}

public struct RadioTuning: Hashable, Sendable {
    public let title: String
    let playlistID: String
    let params: String?
}

public struct Comment: Identifiable, Hashable, Sendable {
    public let id: String
    public let author: String
    public let avatar: URL?
    public let text: String
    /// "2 years ago (edited)"
    public let date: String
    public let likeCount: String?
    public let replyCount: String?
    /// Loads the answers to this comment.
    public let repliesToken: String?
    public let isByArtist: Bool
}

public struct CommentPage: Sendable {
    /// "2.4M", with the first page only.
    public let count: String?
    public let comments: [Comment]
    public let continuation: String?
    public let orders: [Order]

    /// "Top" or "Newest".
    public struct Order: Hashable, Sendable {
        public let title: String
        public let token: String
        public let isSelected: Bool
    }
}

/// What the listener thinks of a song.
public enum Rating: Sendable { case liked, disliked, none }

public struct Lyrics: Hashable, Sendable {
    /// A word, or a syllable of one. Its text includes any space that follows.
    public struct Word: Hashable, Sendable {
        public var text: String
        public let start: TimeInterval
        public let end: TimeInterval
    }

    public struct Line: Hashable, Sendable {
        public let text: String
        /// `nil` when the provider only has plain text.
        public let start: TimeInterval?
        /// Empty unless every word is timed.
        public var words: [Word] = []
    }

    /// Who to thank, with a link to them.
    public struct Credit: Hashable, Sendable {
        public let text: String
        public let url: URL
    }

    public let lines: [Line]
    public let source: String?
    public var credits: [Credit] = []

    public var isSynced: Bool { lines.contains { $0.start != nil } }
    public var hasWordTiming: Bool { lines.contains { !$0.words.isEmpty } }

    /// The line being sung at `time`.
    public func activeLine(at time: TimeInterval) -> Int? {
        lines.lastIndex { line in line.start.map { $0 <= time } ?? false }
    }
}

public struct AccountInfo: Sendable, Hashable, Codable {
    public let name: String
    public let photo: Artwork?
    /// "@name", for accounts with a channel.
    public let handle: String?
    /// Only when the service mentions it.
    public let email: String?
    /// `nil` until known.
    public var isPremium: Bool?

    public init(name: String, photo: Artwork? = nil, handle: String? = nil, email: String? = nil) {
        self.name = name
        self.photo = photo
        self.handle = handle
        self.email = email
    }
}

/// A way to narrow a search, as the service offers it: a kind of result, or a place to look.
public struct SearchOption: Hashable, Sendable {
    public let title: String
    /// Opaque, and different for every kind and place.
    public let params: String?
    public let isSelected: Bool

    public init(title: String, params: String?, isSelected: Bool = false) {
        self.title = title
        self.params = params
        self.isSelected = isSelected
    }
}

public struct SearchResults: Sendable {
    public var page: BrowsePage
    /// "Songs", "Albums"…
    public let filters: [SearchOption]
    /// "YT Music" and, when signed in, "Library".
    public let places: [SearchOption]
}

/// What to offer while someone is still typing.
public struct SearchSuggestions: Hashable, Sendable {
    public var queries: [String]
    public var items: [ShelfItem]

    public init(queries: [String] = [], items: [ShelfItem] = []) {
        self.queries = queries
        self.items = items
    }

    public var isEmpty: Bool { queries.isEmpty && items.isEmpty }
}

public struct SongCredits: Hashable, Sendable {
    /// "Written by" and the people who did.
    public struct Role: Hashable, Sendable {
        public let title: String
        public let names: [String]
    }

    public let roles: [Role]
}
