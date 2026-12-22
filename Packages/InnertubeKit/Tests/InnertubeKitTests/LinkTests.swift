import Foundation
import Testing
@testable import InnertubeKit

@Suite struct LinkTests {
    private func link(_ text: String) throws -> MusicLink? { MusicLink(try #require(URL(string: text))) }

    @Test func `links open what they name`() throws {
        #expect(try link("https://music.youtube.com/") == .home)
        #expect(try link("https://music.youtube.com/watch?v=dQw4w9WgXcQ&si=x") == .video(id: "dQw4w9WgXcQ", playlistID: nil))
        #expect(try link("https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RDAMVM1") == .video(id: "dQw4w9WgXcQ", playlistID: "RDAMVM1"))
        #expect(try link("https://music.youtube.com/playlist?list=PL12") == .page(BrowseEndpoint(id: "VLPL12", kind: .playlist)))
        #expect(try link("https://music.youtube.com/channel/UCabc") == .page(BrowseEndpoint(id: "UCabc", kind: .artist)))
        #expect(try link("https://music.youtube.com/browse/MPREb_x") == .page(BrowseEndpoint(id: "MPREb_x", kind: .album)))
        #expect(try link("https://music.youtube.com/search?q=daft+punk%2B1") == .search("daft punk+1"))
        guard case .invite = try link("https://music.youtube.com/playlist?list=PL12&jct=abc") else { Issue.record("Not an invite"); return }
    }

    @Test(arguments: [
        "https://www.youtube.com/watch?v=dQw4w9WgXcQ", "https://music.youtube.com.example.org/watch?v=dQw4w9WgXcQ",
        "ftp://music.youtube.com/", "https://music.youtube.com/watch", "https://music.youtube.com/browse/a%20b", "https://music.youtube.com/premium",
    ])
    func `other links are left alone`(text: String) throws { #expect(try link(text) == nil) }

    @Test func `settings keep their controls and questions`() throws {
        let url = try #require(Bundle.module.url(forResource: "settings", withExtension: "json", subdirectory: "Fixtures"))
        let groups = Parser.settings(try JSON(data: Data(contentsOf: url)))
        #expect(groups.map(\.title).prefix(3) == ["General", "Privacy & data", "Language & location"])
        guard case .toggle(false, let on, _) = groups[0].items[0].control else { Issue.record("Not a switch"); return }
        #expect(on.local?.item == "SAFETY_MODE")
        guard case .action(let clear) = groups[1].items[0].control else { Issue.record("Not a button"); return }
        #expect(clear.question?.title == "Clear watch history?")
        guard case .menu(_, let places) = groups[2].items[0].control else { Issue.record("Not a menu"); return }
        #expect(places.count > 1)
    }

    @Test func `account settings are sent as changes`() throws {
        let json = #"{"items":[{"settingCategoryCollectionRenderer":{"title":{"runs":[{"text":"General"}]},"items":[{"settingBooleanRenderer":{"title":{"runs":[{"text":"Likes"}]},"enabled":true,"itemId":"L","enableServiceEndpoint":{"setSettingEndpoint":{"settingItemId":"7","boolValue":true}},"disableServiceEndpoint":{"setSettingEndpoint":{"settingItemId":"7","boolValue":false}}}}]}}]}"#
        let item = try #require(Parser.settings(try JSON(data: Data(json.utf8))).first?.items.first)
        guard case .toggle(true, let on, let off) = item.control else { Issue.record("Not a switch"); return }
        #expect(on.target == .flag(item: "7", true))
        #expect(off.target == .flag(item: "7", false))
    }
}
