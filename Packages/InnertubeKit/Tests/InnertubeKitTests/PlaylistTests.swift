import Foundation
import Synchronization
import Testing
@testable import InnertubeKit

/// Answers every request locally and keeps what was sent.
private final class StubServer: URLProtocol {
    static let reply = Mutex("{}")
    static let sent = Mutex<[(path: String, body: Data)]>([])

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        var body = Data()
        if let stream = request.httpBodyStream {
            stream.open()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 { body.append(contentsOf: buffer[..<count]) }
            stream.close()
        }
        Self.sent.withLock { $0.append((request.url!.path(), body)) }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(Self.reply.withLock { $0 }.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

/// The request shapes match the YouTube Music web client as of December 2026.
@Suite(.serialized) struct PlaylistRequestTests {
    let client: InnertubeClient

    init() {
        StubServer.sent.withLock { $0 = [] }
        StubServer.reply.withLock { $0 = #"{"status":"STATUS_SUCCEEDED"}"# }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubServer.self]
        client = InnertubeClient(region: "US", configuration: configuration) {
            SessionCredentials(cookies: [HTTPCookie(properties: [
                .name: "SAPISID", .value: "test", .domain: ".youtube.com", .path: "/",
            ])!])
        }
    }

    private func lastRequest() throws -> (path: String, body: JSON) {
        let last = try #require(StubServer.sent.withLock { $0.last })
        return (last.path, try JSON(data: last.body))
    }

    @Test func `creating sends the details and first songs`() async throws {
        StubServer.reply.withLock { $0 = #"{"playlistId":"PLnew"}"# }
        let id = try await client.createPlaylist(PlaylistDetails(title: "Mix", description: "Mine", privacy: .unlisted), videoIDs: ["a"])
        let request = try lastRequest()
        #expect(id == "PLnew")
        #expect(request.path == "/youtubei/v1/playlist/create")
        #expect(request.body["title"].string == "Mix")
        #expect(request.body["description"].string == "Mine")
        #expect(request.body["privacyStatus"].string == "UNLISTED")
        #expect(request.body["videoIds"][0].string == "a")
    }

    @Test func `inviting returns the link the service made`() async throws {
        StubServer.reply.withLock {
            $0 = #"{"status":"STATUS_SUCCEEDED","collaborationInviteLink":"https://music.youtube.com/playlist?list=PL1&jct=abc_1"}"#
        }
        let invite = try await client.invite(toPlaylist: "PL1")
        #expect(try lastRequest().body["actions"][0]["action"].string == "ACTION_CREATE_COLLABORATION_INVITE_LINK")
        #expect(invite.playlistID == "PL1")

        try await client.join(invite)
        let request = try lastRequest()
        #expect(request.body["playlistId"].string == "PL1")
        #expect(request.body["actions"][0]["action"].string == "ACTION_JOIN_COLLABORATION")
        #expect(request.body["actions"][0]["joinCollaborationToken"].string == "abc_1")
    }

    @Test func `inviting fails without a link`() async throws {
        await #expect(throws: InnertubeError.self) { try await client.invite(toPlaylist: "PL1") }
    }

    @Test func `stopping closes the playlist to others`() async throws {
        try await client.stopCollaboration(onPlaylist: "PL1")
        let action = try lastRequest().body["actions"][0]
        #expect(action["action"].string == "ACTION_SET_CLOSED_TO_CONTRIBUTIONS")
        #expect(action["closedToContributions"].bool == true)
    }

    @Test(arguments: [
        "", "hello", "https://music.youtube.com/playlist?list=PL1", "https://music.youtube.com/playlist?jct=a",
        "https://youtube.com.example.org/playlist?list=PL1&jct=a", "https://notyoutube.com/playlist?list=PL1&jct=a",
    ])
    func `other links are not invites`(text: String) { #expect(PlaylistInvite(text) == nil) }

    @Test func `editing sends name, description, and privacy`() async throws {
        try await client.update(PlaylistDetails(title: "New", description: "", privacy: .public), playlistID: "PL1")
        let request = try lastRequest()
        #expect(request.path == "/youtubei/v1/browse/edit_playlist")
        #expect(request.body["playlistId"].string == "PL1")
        #expect(request.body["actions"][0]["playlistName"].string == "New")
        #expect(request.body["actions"][1]["playlistDescription"].string == "")
        #expect(request.body["actions"][2]["playlistPrivacy"].string == "PUBLIC")
    }

    @Test func `adding, removing, and moving name the right entries`() async throws {
        try await client.add(videoID: "v", toPlaylist: "PL1")
        var action = try lastRequest().body["actions"][0]
        #expect(action["action"].string == "ACTION_ADD_VIDEO")
        #expect(action["addedVideoId"].string == "v")

        try await client.remove(videoID: "v", itemID: "s", fromPlaylist: "PL1")
        action = try lastRequest().body["actions"][0]
        #expect(action["action"].string == "ACTION_REMOVE_VIDEO")
        #expect(action["setVideoId"].string == "s")
        #expect(action["removedVideoId"].string == "v")

        try await client.move(itemID: "s", before: "t", inPlaylist: "PL1")
        action = try lastRequest().body["actions"][0]
        #expect(action["action"].string == "ACTION_MOVE_VIDEO_BEFORE")
        #expect(action["movedSetVideoIdSuccessor"].string == "t")

        try await client.move(itemID: "s", before: nil, inPlaylist: "PL1")
        #expect(try !lastRequest().body["actions"][0]["movedSetVideoIdSuccessor"].exists)
    }

    @Test func `deleting names the playlist`() async throws {
        try await client.deletePlaylist("PL1")
        let request = try lastRequest()
        #expect(request.path == "/youtubei/v1/playlist/delete")
        #expect(request.body["playlistId"].string == "PL1")
    }

    @Test func `a refused edit throws`() async {
        StubServer.reply.withLock { $0 = #"{"status":"STATUS_FAILED"}"# }
        await #expect(throws: InnertubeError.changeRefused) { try await client.add(videoID: "v", toPlaylist: "PL1") }
    }

    @Test func `signed out, nothing is sent`() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubServer.self]
        let anonymous = InnertubeClient(region: "US", configuration: configuration)
        await #expect(throws: InnertubeError.signInRequired) { try await anonymous.deletePlaylist("PL1") }
        #expect(StubServer.sent.withLock { $0.isEmpty })
    }
}

/// Written by hand from the web client's templates: these responses need an account.
struct PlaylistParsingTests {
    @Test func `an owned playlist is editable and its rows can be moved`() throws {
        let json = try JSON(data: Data(#"""
        {"contents":{"twoColumnBrowseResultsRenderer":{
          "tabs":[{"tabRenderer":{"content":{"sectionListRenderer":{"contents":[{"musicEditablePlaylistDetailHeaderRenderer":{
            "header":{"musicResponsiveHeaderRenderer":{"title":{"runs":[{"text":"Road trip"}]},"buttons":[]}},
            "editHeader":{"musicPlaylistEditHeaderRenderer":{"playlistId":"PL1","title":{"runs":[{"text":"Road trip"}]},
              "description":{"runs":[{"text":"Loud"}]},"privacy":"UNLISTED"}}}}]}}}}],
          "secondaryContents":{"sectionListRenderer":{"contents":[{"musicPlaylistShelfRenderer":{"contents":[
            {"musicResponsiveListItemRenderer":{"playlistItemData":{"videoId":"v","playlistSetVideoId":"s"},
              "flexColumns":[{"musicResponsiveListItemFlexColumnRenderer":{"text":{"runs":[{"text":"Song"}]}}}]}}]}}]}}}}}
        """#.utf8))
        let page = Parser.page(json)
        #expect(page.header?.playlistID == "PL1")
        #expect(page.header?.editable == PlaylistDetails(title: "Road trip", description: "Loud", privacy: .unlisted))
        #expect(page.tracks.first?.playlistItemID == "s")
    }

    @Test func `someone else's playlist is not editable`() throws {
        let url = try #require(Bundle.module.url(forResource: "playlist", withExtension: "json", subdirectory: "Fixtures"))
        let page = Parser.page(try JSON(data: Data(contentsOf: url)))
        #expect(page.header != nil)
        #expect(page.header?.editable == nil)
    }

    @Test func `playlist options list titles and identifiers`() throws {
        let json = try JSON(data: Data(#"""
        {"contents":[{"addToPlaylistRenderer":{"playlists":[
          {"playlistAddToOptionRenderer":{"playlistId":"PL1","title":{"runs":[{"text":"Road trip"}]},"shortBylineText":{"runs":[{"text":"12 songs"}]}}},
          {"playlistAddToOptionRenderer":{"title":{"simpleText":"Gym"},"addToPlaylistServiceEndpoint":{"playlistEditEndpoint":{"playlistId":"PL2"}}}}
        ]}}]}
        """#.utf8))
        let options = Parser.playlistOptions(json)
        #expect(options.map(\.id) == ["PL1", "PL2"])
        #expect(options.map(\.title) == ["Road trip", "Gym"])
        #expect(options[0].subtitle == "12 songs")
    }
}
