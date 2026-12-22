import Foundation

/// Community lyrics services by the Better Lyrics project. Both are free to read without a key.
public enum LyricsService: String, CaseIterable, Sendable {
    /// Word-timed lyrics, matched by title, artist, album, and length.
    case betterLyrics
    /// Lyrics people submit and vote on, matched by video.
    case unison
}

/// Asks the enabled services in order, then YouTube Music.
public actor LyricsFinder {
    private struct Key: Hashable { let videoID: String; let services: [LyricsService] }

    private let client: InnertubeClient
    private let session: URLSession
    private var found: [Key: Lyrics?] = [:]

    public init(client: InnertubeClient, configuration: URLSessionConfiguration = .ephemeral) {
        self.client = client
        configuration.httpCookieStorage = nil
        // There is always another source, so don't keep the reader waiting on a slow one.
        configuration.timeoutIntervalForRequest = 6
        configuration.httpAdditionalHeaders = ["User-Agent": "LiquidMusic"]
        session = URLSession(configuration: configuration)
    }

    /// `nil` means nobody has lyrics for this track.
    public func lyrics(for track: Track, using services: [LyricsService]) async throws -> Lyrics? {
        let key = Key(videoID: track.videoID, services: services)
        if let known = found[key] { return known }

        let track = services.contains(.betterLyrics) ? await completed(track) : track
        var unsynced: Lyrics?
        for service in services {
            try Task.checkCancellation()
            guard let lyrics = await ask(service, for: track) else { continue }
            if lyrics.isSynced { return remember(lyrics, key) }
            unsynced = unsynced ?? lyrics
        }
        do {
            let own = try await client.lyrics(for: track.videoID)
            if let own, own.isSynced || unsynced == nil { return remember(own, key) }
            return remember(unsynced ?? own, key)
        } catch {
            try Task.checkCancellation()
            guard let unsynced else { throw error }
            return unsynced
        }
    }

    private func remember(_ lyrics: Lyrics?, _ key: Key) -> Lyrics? {
        if found.count > 200 { found = [:] }
        found[key] = .some(lyrics)
        return lyrics
    }

    /// Some lists leave out the album or length, which the queue always has.
    private func completed(_ track: Track) async -> Track {
        guard track.album == nil || track.duration == nil,
              let full = try? await client.queue(videoID: track.videoID).tracks.first(where: { $0.videoID == track.videoID })
        else { return track }
        var track = track
        track.album = track.album ?? full.album
        track.duration = track.duration ?? full.duration
        if track.artists.isEmpty { track.artists = full.artists }
        return track
    }

    /// Any failure means "try the next one".
    private func ask(_ service: LyricsService, for track: Track) async -> Lyrics? {
        guard let url = Self.url(service, for: track),
              let (data, response) = try? await session.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSON(data: data) else { return nil }
        return switch service {
        case .betterLyrics: Self.betterLyrics(json)
        case .unison: Self.unison(json, videoID: track.videoID)
        }
    }

    static func url(_ service: LyricsService, for track: Track) -> URL? {
        switch service {
        case .betterLyrics:
            // Without a key only cached songs are served, and the cache is keyed by all of these.
            guard !track.artists.isEmpty, let duration = track.duration else { return nil }
            return URL(string: "https://api.betterlyrics.org/getLyrics")!.appending(queryItems: [
                URLQueryItem(name: "s", value: track.title), URLQueryItem(name: "a", value: track.artistLine),
                URLQueryItem(name: "al", value: track.album?.text ?? ""), URLQueryItem(name: "d", value: String(Int(duration))),
                URLQueryItem(name: "videoId", value: track.videoID),
            ])
        case .unison:
            return URL(string: "https://unison.betterlyrics.org/lyrics")!
                .appending(queryItems: [URLQueryItem(name: "v", value: track.videoID)])
        }
    }

    static func betterLyrics(_ json: JSON) -> Lyrics? {
        guard let document = json["ttml"].string else { return nil }
        let lines = TTMLParser.lines(in: document)
        guard !lines.isEmpty else { return nil }
        return Lyrics(lines: lines, source: nil, credits: [
            Lyrics.Credit(text: "Lyrics from Better Lyrics", url: URL(string: "https://better-lyrics.boidu.dev")!),
        ])
    }

    /// Unison asks every app to credit it and the person who submitted the lyrics, with links.
    static func unison(_ json: JSON, videoID: String) -> Lyrics? {
        let data = json["data"]
        guard let document = data["lyrics"].string else { return nil }
        let lines: [Lyrics.Line] = switch data["format"].string {
        case "ttml": TTMLParser.lines(in: document)
        case "lrc": LRCParser.lines(in: document)
        default: document.components(separatedBy: .newlines).map { Lyrics.Line(text: $0, start: nil) }
        }
        guard !lines.isEmpty else { return nil }
        let site = URL(string: "https://unison.betterlyrics.org")!
        var credits = [Lyrics.Credit(text: "Lyrics from Unison", url: site.appending(path: "song").appending(path: videoID))]
        if let name = data["submitter"]["displayName"].string, let id = data["submitter"]["keyId"].string {
            credits.append(Lyrics.Credit(text: "Submitted by \(name)", url: site.appending(path: "curator").appending(path: id)))
        }
        return Lyrics(lines: lines, source: nil, credits: credits)
    }
}
