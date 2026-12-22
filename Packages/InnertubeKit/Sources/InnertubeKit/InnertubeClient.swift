import CryptoKit
import Foundation

public enum InnertubeError: LocalizedError, Equatable {
    case signInRequired
    case server(status: Int)
    case unreadableResponse
    case changeRefused

    public var errorDescription: String? {
        switch self {
        case .signInRequired: "Sign in to YouTube Music to see this."
        case .server(let status): "YouTube Music returned an error (\(status))."
        case .unreadableResponse: "YouTube Music sent a response this app doesn’t understand."
        case .changeRefused: "YouTube Music didn’t accept that change."
        }
    }
}

/// The signed-in browser session, read from the web view's cookie store for each request.
public struct SessionCredentials: Sendable {
    let cookieHeader: String
    let sapisid: String

    /// Returns `nil` when the cookies don't belong to a signed-in session.
    public init?(cookies: [HTTPCookie]) {
        let relevant = cookies.filter { cookie in
            let domain = cookie.domain.hasPrefix(".") ? String(cookie.domain.dropFirst()) : cookie.domain
            return domain == "youtube.com" || domain == "music.youtube.com"
        }
        guard let secret = relevant.first(where: { $0.name == "SAPISID" })
            ?? relevant.first(where: { $0.name == "__Secure-3PAPISID" }) else { return nil }
        sapisid = secret.value
        cookieHeader = relevant.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
    }

    /// Google's first-party scheme: SHA-1 over timestamp, session cookie, and origin.
    func authorization(origin: String, at date: Date) -> String {
        let timestamp = Int(date.timeIntervalSince1970)
        let digest = Insecure.SHA1.hash(data: Data("\(timestamp) \(sapisid) \(origin)".utf8))
        return "SAPISIDHASH \(timestamp)_" + digest.map { String(format: "%02x", $0) }.joined()
    }
}

public actor InnertubeClient {
    public static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    private enum Client { case web, android }

    private static let origin = "https://music.youtube.com"
    private let session: URLSession
    private var region: String
    private var isRestricted = false
    private let credentials: @Sendable () async -> SessionCredentials?
    /// Ties anonymous requests together so recommendations stay consistent.
    private var visitorData: String?

    public init(
        region: String? = nil,
        isRestricted: Bool = false,
        configuration: URLSessionConfiguration = .ephemeral,
        credentials: @escaping @Sendable () async -> SessionCredentials? = { nil }
    ) {
        // Cookies are attached explicitly, never stored by this session.
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.timeoutIntervalForRequest = 20
        session = URLSession(configuration: configuration)
        self.region = region ?? Locale.current.region?.identifier ?? "US"
        self.isRestricted = isRestricted
        self.credentials = credentials
    }

    /// Call after signing in or out.
    public func resetVisitor() { visitorData = nil }

    /// Which country's music to show, and whether to leave out mature content.
    public func setPreferences(region: String?, isRestricted: Bool) {
        self.region = region ?? Locale.current.region?.identifier ?? "US"
        self.isRestricted = isRestricted
    }

    // MARK: Browse

    public func page(_ endpoint: BrowseEndpoint) async throws -> BrowsePage {
        var body: [String: Any] = ["browseId": endpoint.id]
        body["params"] = endpoint.params
        var page = Parser.page(try await send("browse", body))
        // A show's page doesn't name the playlist its episodes are in.
        if endpoint.id.hasPrefix("MPSP") { page.header?.playlistID = String(endpoint.id.dropFirst(4)) }
        return page
    }

    /// `country` is one of the page's ``BrowsePage/countries``.
    public func charts(country: String?) async throws -> BrowsePage {
        var body: [String: Any] = ["browseId": "FEmusic_charts"]
        if let country { body["formData"] = ["selectedValues": [country]] }
        return Parser.page(try await send("browse", body))
    }

    public func morePage(_ token: String) async throws -> BrowsePage {
        Parser.pageContinuation(try await send("browse", ["continuation": token]))
    }

    public func moreItems(_ token: String, inSearch: Bool = false) async throws -> ShelfContinuation {
        Parser.shelfContinuation(try await send(inSearch ? "search" : "browse", ["continuation": token]))
    }

    // MARK: Search

    /// `params` come from a ``SearchOption`` of an earlier search.
    public func search(_ query: String, params: String? = nil) async throws -> SearchResults {
        var body: [String: Any] = ["query": query]
        body["params"] = params
        return Parser.search(try await send("search", body))
    }

    public func suggestions(for input: String) async throws -> SearchSuggestions {
        Parser.suggestions(try await send("music/get_search_suggestions", ["input": input]))
    }

    // MARK: Queue and lyrics

    /// Up next for a track or playlist. A `RDAMVM<videoID>` playlist is that track's radio.
    public func queue(videoID: String? = nil, playlistID: String? = nil, params: String? = nil) async throws -> WatchQueue {
        var body: [String: Any] = ["isAudioOnly": true, "enablePersistentPlaylistPanel": true]
        body["videoId"] = videoID
        body["playlistId"] = playlistID
        body["params"] = params
        return Parser.queue(try await send("next", body))
    }

    public func radio(for videoID: String) async throws -> WatchQueue {
        try await queue(videoID: videoID, playlistID: "RDAMVM" + videoID)
    }

    public func radio(tunedTo tuning: RadioTuning) async throws -> WatchQueue {
        try await queue(playlistID: tuning.playlistID, params: tuning.params)
    }

    public func comments(_ token: String) async throws -> CommentPage {
        Parser.comments(try await send("next", ["continuation": token]))
    }

    public func moreQueue(_ token: String) async throws -> WatchQueue {
        Parser.queue(try await send("next", ["continuation": token, "isAudioOnly": true]))
    }

    /// `nil` means the track has no lyrics.
    public func lyrics(for videoID: String) async throws -> Lyrics? {
        guard let id = try await queue(videoID: videoID).lyricsID else { return nil }
        // Only the mobile client gets timestamps. If that stops working, plain text still does.
        if let timed = try? await send("browse", ["browseId": id], as: .android), let lyrics = Parser.timedLyrics(timed) {
            return lyrics
        }
        return Parser.plainLyrics(try await send("browse", ["browseId": id]))
    }

    /// Who wrote, performed, and produced a song. Videos often have none.
    public func credits(for videoID: String) async throws -> SongCredits {
        Parser.credits(try await send("browse", ["browseId": "MPTC" + videoID]))
    }

    // MARK: Account

    public func account() async throws -> AccountInfo? {
        try await requireSignIn()
        return Parser.account(try await send("account/account_menu", [:]))
    }

    /// Whether the account has Premium, which only the website's own page says. `nil` when it can't tell.
    public func hasPremium() async -> Bool? {
        guard let credentials = await credentials() else { return nil }
        var request = URLRequest(url: URL(string: Self.origin + "/")!)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(credentials.cookieHeader, forHTTPHeaderField: "Cookie")
        guard let (data, response) = try? await session.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let page = String(decoding: data, as: UTF8.self)
        guard page.contains(#""LOGGED_IN":true"#) else { return nil }
        if page.contains(#""IS_SUBSCRIBER":true"#) { return true }
        return page.contains(#""IS_SUBSCRIBER":false"#) ? false : nil
    }

    public func settings() async throws -> [SettingsGroup] { Parser.settings(try await send("account/get_setting", [:])) }

    /// Changes that the app keeps itself aren't sent.
    public func apply(_ change: SettingChange) async throws {
        switch change.target {
        case .flag(let item, let value):
            try await requireSignIn()
            _ = try await send("account/set_setting", ["settingItemId": item, "newValue": ["boolValue": value]])
        case .choice(let item, let value):
            try await requireSignIn()
            _ = try await send("account/set_setting", ["settingItemId": item, "newValue": ["stringValue": value]])
        case .feedback(let token):
            let result = try await send("feedback", ["feedbackTokens": [token]])
            guard result["feedbackResponses"][0]["isProcessed"].bool != false else { throw InnertubeError.changeRefused }
        case .local: break
        }
    }

    // MARK: Library changes

    public func rate(_ rating: Rating, videoID: String) async throws {
        try await rate(rating, target: ["videoId": videoID])
    }

    /// Saves an album or playlist to the library, or removes it.
    public func setSaved(_ saved: Bool, playlistID: String) async throws {
        try await rate(saved ? .liked : .none, target: ["playlistId": playlistID])
    }

    public func setSubscribed(_ subscribed: Bool, channelID: String) async throws {
        try await requireSignIn()
        _ = try await send(subscribed ? "subscription/subscribe" : "subscription/unsubscribe", ["channelIds": [channelID]])
    }

    // MARK: Playlists

    /// The user's own playlists that can take this song.
    public func playlistOptions(for videoID: String) async throws -> [PlaylistOption] {
        try await requireSignIn()
        return Parser.playlistOptions(try await send(
            "playlist/get_add_to_playlist", ["videoIds": [videoID], "excludeWatchLater": true]
        ))
    }

    /// Returns the new playlist's identifier.
    public func createPlaylist(_ details: PlaylistDetails, videoIDs: [String] = []) async throws -> String {
        try await requireSignIn()
        var body: [String: Any] = [
            "title": details.title, "description": details.description, "privacyStatus": details.privacy.rawValue,
        ]
        if !videoIDs.isEmpty { body["videoIds"] = videoIDs }
        guard let id = try await send("playlist/create", body)["playlistId"].string else { throw InnertubeError.changeRefused }
        return id
    }

    public func deletePlaylist(_ id: String) async throws {
        try await requireSignIn()
        _ = try await send("playlist/delete", ["playlistId": id])
    }

    public func update(_ details: PlaylistDetails, playlistID: String) async throws {
        try await edit(playlistID, [
            ["action": "ACTION_SET_PLAYLIST_NAME", "playlistName": details.title],
            ["action": "ACTION_SET_PLAYLIST_DESCRIPTION", "playlistDescription": details.description],
            ["action": "ACTION_SET_PLAYLIST_PRIVACY", "playlistPrivacy": details.privacy.rawValue],
        ])
    }

    /// The service refuses songs the playlist already has.
    public func add(videoID: String, toPlaylist id: String) async throws {
        try await edit(id, [["action": "ACTION_ADD_VIDEO", "addedVideoId": videoID]])
    }

    public func remove(videoID: String, itemID: String, fromPlaylist id: String) async throws {
        try await edit(id, [["action": "ACTION_REMOVE_VIDEO", "setVideoId": itemID, "removedVideoId": videoID]])
    }

    /// Puts an entry in front of another, or last when `successor` is `nil`.
    public func move(itemID: String, before successor: String?, inPlaylist id: String) async throws {
        var action = ["action": "ACTION_MOVE_VIDEO_BEFORE", "setVideoId": itemID]
        action["movedSetVideoIdSuccessor"] = successor
        try await edit(id, [action])
    }

    /// Makes a link that lets others add songs. A private playlist stays closed to them.
    public func invite(toPlaylist id: String) async throws -> PlaylistInvite {
        let result = try await edit(id, [["action": "ACTION_CREATE_COLLABORATION_INVITE_LINK"]])
        guard let invite = result["collaborationInviteLink"].string.flatMap(PlaylistInvite.init) else { throw InnertubeError.changeRefused }
        return invite
    }

    public func join(_ invite: PlaylistInvite) async throws {
        try await edit(invite.playlistID, [["action": "ACTION_JOIN_COLLABORATION", "joinCollaborationToken": invite.token]])
    }

    /// Only the owner can change the playlist after this.
    public func stopCollaboration(onPlaylist id: String) async throws {
        try await edit(id, [["action": "ACTION_SET_CLOSED_TO_CONTRIBUTIONS", "closedToContributions": true]])
    }

    @discardableResult
    private func edit(_ playlistID: String, _ actions: [[String: any Sendable]]) async throws -> JSON {
        try await requireSignIn()
        let result = try await send("browse/edit_playlist", ["playlistId": playlistID, "actions": actions])
        guard result["status"].string == "STATUS_SUCCEEDED" else { throw InnertubeError.changeRefused }
        return result
    }

    private func rate(_ rating: Rating, target: [String: String]) async throws {
        try await requireSignIn()
        let action = switch rating {
        case .liked: "like"
        case .disliked: "dislike"
        case .none: "removelike"
        }
        _ = try await send("like/" + action, ["target": target])
    }

    private func requireSignIn() async throws {
        if await credentials() == nil { throw InnertubeError.signInRequired }
    }

    // MARK: Transport

    private func send(_ endpoint: String, _ body: sending [String: Any], as client: Client = .web) async throws -> JSON {
        var context: [String: Any] = ["hl": "en", "gl": region]
        switch client {
        case .web:
            context["clientName"] = "WEB_REMIX"
            context["clientVersion"] = Self.webVersion(for: .now)
        case .android:
            context["clientName"] = "ANDROID_MUSIC"
            context["clientVersion"] = "7.21.50"
        }
        context["visitorData"] = visitorData

        var payload = body
        payload["context"] = ["client": context, "user": ["enableSafetyMode": isRestricted]]

        let url = URL(string: "\(Self.origin)/youtubei/v1/\(endpoint)?prettyPrint=false")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.origin, forHTTPHeaderField: "Origin")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        if client == .web, let credentials = await credentials() {
            request.setValue(credentials.cookieHeader, forHTTPHeaderField: "Cookie")
            request.setValue(credentials.authorization(origin: Self.origin, at: .now), forHTTPHeaderField: "Authorization")
            request.setValue("0", forHTTPHeaderField: "X-Goog-AuthUser")
        }

        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200..<300: break
        case 401, 403: throw InnertubeError.signInRequired
        default: throw InnertubeError.server(status: status)
        }
        guard let json = try? JSON(data: data) else { throw InnertubeError.unreadableResponse }
        if client == .web, visitorData == nil {
            visitorData = json["responseContext"]["visitorData"].string
        }
        return json
    }

    /// The web client is versioned by date, and the server accepts any recent one.
    private static func webVersion(for date: Date) -> String {
        let day = date.formatted(.iso8601.year().month().day().dateSeparator(.omitted))
        return "1.\(day).01.00"
    }
}
