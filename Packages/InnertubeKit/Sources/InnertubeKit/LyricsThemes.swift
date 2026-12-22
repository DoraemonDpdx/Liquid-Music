import Foundation

/// A lyrics theme from the Better Lyrics marketplace.
public struct LyricsTheme: Identifiable, Hashable, Sendable, Codable {
    public let id: String
    public let title: String
    public let details: String
    /// GitHub user names.
    public let creators: [String]
    public let version: String
    public let tags: [String]
    /// "owner/name" on GitHub.
    public let repository: String
    /// Where the build is in the registry.
    let path: String
    let images: [String]
    /// The theme brings an animated background of its own.
    public let hasShaders: Bool

    public var imageURLs: [URL] { images.map { LyricsThemeCatalog.registry.appending(path: "\(path)/images/\($0)") } }
    public var repositoryURL: URL { URL(string: "https://github.com")!.appending(path: repository) }
}

public struct LyricsThemeStats: Hashable, Sendable {
    public let installs: Int
    /// Out of five, or `nil` before anyone has rated it.
    public let rating: Double?
    public let ratingCount: Int
}

public struct LyricsThemeStyle: Hashable, Sendable, Codable {
    public let source: String
    /// Written in RICS, which compiles to CSS.
    public let isRICS: Bool

    public init(source: String, isRICS: Bool) {
        self.source = source
        self.isRICS = isRICS
    }
}

/// Reads the public registry at github.com/better-lyrics/themes. Nothing is sent but the requests themselves.
public struct LyricsThemeCatalog: Sendable {
    static let registry = URL(string: "https://raw.githubusercontent.com/better-lyrics/themes/master")!
    private static let store = URL(string: "https://themes.betterlyrics.org")!
    private let session: URLSession

    public init(session: URLSession = URLSession(configuration: .ephemeral)) { self.session = session }

    public func themes() async throws -> [LyricsTheme] {
        let index = try JSON(data: try await data("index.lock.json"))
        let entries = index["themes"].array.compactMap(Entry.init)
        guard !entries.isEmpty else { throw InnertubeError.unreadableResponse }
        return await withTaskGroup(of: LyricsTheme?.self) { group in
            var waiting = entries.makeIterator()
            func addNext() {
                guard let entry = waiting.next() else { return }
                group.addTask { await theme(entry) }
            }
            for _ in 0..<8 { addNext() }
            var themes: [LyricsTheme] = []
            for await theme in group {
                if let theme { themes.append(theme) }
                addNext()
            }
            return themes.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
    }

    public func stats() async throws -> [String: LyricsThemeStats] {
        struct Entry: Decodable { let installs: Int?; let rating: Double?; let ratingCount: Int? }
        let (data, _) = try await session.data(from: Self.store.appending(path: "api/stats"))
        return try JSONDecoder().decode([String: Entry].self, from: data).mapValues {
            let count = $0.ratingCount ?? 0
            return LyricsThemeStats(installs: $0.installs ?? 0, rating: count > 0 ? $0.rating : nil, ratingCount: count)
        }
    }

    public func style(of theme: LyricsTheme) async throws -> LyricsThemeStyle {
        for (file, isRICS) in [("style.rics", true), ("style.css", false)] {
            if let data = try? await data("\(theme.path)/\(file)") {
                return LyricsThemeStyle(source: String(decoding: data, as: UTF8.self), isRICS: isRICS)
            }
            try Task.checkCancellation()
        }
        throw InnertubeError.unreadableResponse
    }

    // MARK: Internals

    struct Entry {
        let id: String
        let repository: String
        let path: String

        /// Newest build first. Both parts end up in file paths, so anything unusual is refused.
        init?(_ json: JSON) {
            guard let id = json["id"].string, id.wholeMatch(of: /[A-Za-z0-9_-]+/) != nil else { return nil }
            let path = json["builds"][0]["path"].string ?? "themes/\(id)"
            guard path.wholeMatch(of: /themes(\/[A-Za-z0-9_][A-Za-z0-9_.-]*)+/) != nil else { return nil }
            self.id = id
            self.path = path
            repository = json["repo"].string ?? ""
        }
    }

    static func theme(_ entry: Entry, metadata json: JSON, description: String?) -> LyricsTheme? {
        guard let title = json["title"].string else { return nil }
        let isImage = { (name: String) in name.wholeMatch(of: /[^\/\\]+\.(png|jpe?g|gif|webp)/.ignoresCase()) != nil }
        return LyricsTheme(
            id: entry.id, title: title, details: description ?? json["description"].string ?? "",
            creators: json["creators"].array.compactMap(\.string), version: json["version"].string ?? "",
            tags: json["tags"].array.compactMap(\.string), repository: entry.repository, path: entry.path,
            images: json["images"].array.compactMap(\.string).filter(isImage), hasShaders: json["hasShaders"].bool ?? false
        )
    }

    private func theme(_ entry: Entry) async -> LyricsTheme? {
        guard let data = try? await data("\(entry.path)/metadata.json"), let json = try? JSON(data: data) else { return nil }
        // A longer description, for themes that have one.
        let text = json["description"].string == nil ? try? await self.data("\(entry.path)/DESCRIPTION.md") : nil
        return Self.theme(entry, metadata: json, description: text.map { String(decoding: $0, as: UTF8.self) })
    }

    private func data(_ path: String) async throws -> Data {
        let (data, response) = try await session.data(from: Self.registry.appending(path: path))
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw InnertubeError.server(status: status) }
        return data
    }
}
