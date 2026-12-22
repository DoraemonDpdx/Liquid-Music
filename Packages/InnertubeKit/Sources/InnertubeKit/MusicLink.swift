import Foundation

/// What an address on music.youtube.com points to.
public enum MusicLink: Hashable, Sendable {
    case video(id: String, playlistID: String?)
    case page(BrowseEndpoint)
    case search(String)
    case invite(PlaylistInvite)
    case home

    /// `nil` for other sites, and for pages only the website has.
    public init?(_ url: URL) {
        guard ["http", "https"].contains(url.scheme?.lowercased()), url.host()?.lowercased() == "music.youtube.com" else { return nil }
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        // Websites write a space in a query as a plus sign.
        let query = components?.percentEncodedQuery?.replacing("+", with: "%20")
        components?.percentEncodedQuery = query
        let items = components?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        let list = value("list").flatMap(Self.identifier)
        let path = url.pathComponents.filter { $0 != "/" }

        switch path.first {
        case nil: self = .home
        case "watch":
            if let video = value("v").flatMap(Self.identifier) {
                self = .video(id: video, playlistID: list)
            } else if let list {
                self = .page(BrowseEndpoint(id: "VL" + list, kind: .playlist))
            } else {
                return nil
            }
        case "playlist":
            guard let list else { return nil }
            self = PlaylistInvite(url.absoluteString).map(Self.invite) ?? .page(BrowseEndpoint(id: "VL" + list, kind: .playlist))
        case "channel", "browse":
            guard path.count == 2, let id = Self.identifier(path[1]) else { return nil }
            let kind: BrowseEndpoint.Kind = id.hasPrefix("UC") ? .artist : id.hasPrefix("MPRE") ? .album : id.hasPrefix("VL") ? .playlist : .other
            self = .page(BrowseEndpoint(id: id, kind: kind))
        case "search":
            guard let query = value("q")?.trimmingCharacters(in: .whitespaces), !query.isEmpty else { return nil }
            self = .search(query)
        default: return nil
        }
    }

    private static func identifier(_ text: String) -> String? {
        text.wholeMatch(of: /[A-Za-z0-9_-]{2,120}/) == nil ? nil : text
    }
}
