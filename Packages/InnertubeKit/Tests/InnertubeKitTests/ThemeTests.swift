import Foundation
import Testing
@testable import InnertubeKit

struct ThemeTests {
    private func json(_ text: String) throws -> JSON { try JSON(data: Data(text.utf8)) }

    @Test func `the newest build is used`() throws {
        let entry = try #require(LyricsThemeCatalog.Entry(json(
            #"{"id":"glow","repo":"a/b","builds":[{"path":"themes/glow/2.0"},{"path":"themes/glow"}]}"#
        )))
        #expect(entry.path == "themes/glow/2.0")
        let theme = try #require(LyricsThemeCatalog.theme(entry, metadata: json(
            #"{"title":"Glow","creators":["a"],"version":"2.0","images":["1.png","../x.png","a.html"]}"#
        ), description: nil))
        #expect(theme.imageURLs.map(\.absoluteString) == [
            "https://raw.githubusercontent.com/better-lyrics/themes/master/themes/glow/2.0/images/1.png",
        ])
    }

    @Test(arguments: [
        #"{"id":"../evil"}"#, #"{"id":"ok","builds":[{"path":"themes/../../evil"}]}"#, #"{"id":"ok","builds":[{"path":"/etc"}]}"#, "{}",
    ])
    func `unsafe paths are refused`(entry: String) throws {
        #expect(try LyricsThemeCatalog.Entry(json(entry)) == nil)
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["LIVE"] != nil))
    func `the marketplace loads`() async throws {
        let catalog = LyricsThemeCatalog()
        let themes = try await catalog.themes()
        #expect(themes.count > 20)
        #expect(try await catalog.stats().count > 10)
        for theme in themes {
            #expect(try await !catalog.style(of: theme).source.isEmpty, "\(theme.id)")
        }
    }
}
