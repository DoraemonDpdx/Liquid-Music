import Foundation
import Testing
@testable import InnertubeKit

private func fixture(_ name: String) throws -> JSON {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try JSON(data: Data(contentsOf: url))
}

/// Saved responses from December 2026.
struct ParserTests {
    @Test func `account menu gives name, largest photo and handle`() throws {
        let menu = """
        {"actions":[{"openPopupAction":{"popup":{"multiPageMenuRenderer":{"header":{"activeAccountHeaderRenderer":{
        "accountName":{"runs":[{"text":"Ada Lovelace"}]},"channelHandle":{"runs":[{"text":"@ada"}]},
        "accountPhoto":{"thumbnails":[{"url":"https://yt3.ggpht.com/a=s48"},{"url":"https://yt3.ggpht.com/a=s108"}]}}}}}}}]}
        """
        let account = try #require(Parser.account(try JSON(data: Data(menu.utf8))))
        #expect(account.name == "Ada Lovelace")
        #expect(account.handle == "@ada")
        #expect(account.photo?.url.absoluteString == "https://yt3.ggpht.com/a=s108")
        #expect(account.email == nil)
    }

    @Test func `home has titled carousels and a continuation`() throws {
        let page = Parser.page(try fixture("home"))
        #expect(page.shelves.count == 2)
        #expect(page.shelves.allSatisfy { $0.layout == .carousel && $0.title != nil && $0.items.count == 10 })
        #expect(page.shelves[0].cards[0].endpoint.kind == .playlist)
        #expect(page.shelves[0].cards[0].playlistID != nil)
        #expect(page.continuation != nil)
    }

    @Test func `album tracks inherit artwork and album from the header`() throws {
        let page = Parser.page(try fixture("album"))
        let header = try #require(page.header)
        #expect(header.title == "Random Access Memories")
        #expect(header.byline?.text == "Daft Punk")
        #expect(header.playlistID?.hasPrefix("OLAK5uy") == true)
        let first = try #require(page.tracks.first)
        #expect(page.tracks.count == 13)
        #expect(first.title == "Give Life Back to Music")
        #expect(first.duration == 276)
        #expect(first.artwork == header.artwork)
        #expect(first.album?.text == "Random Access Memories")
        #expect(page.tracks.allSatisfy { !$0.artists.isEmpty })
    }

    @Test func `artist has a channel, artwork, and top songs`() throws {
        let page = Parser.page(try fixture("artist"))
        #expect(page.header?.title == "Daft Punk")
        #expect(page.header?.channelID != nil)
        #expect(page.header?.artwork != nil)
        #expect(page.shelves.first?.title == "Top songs")
        #expect(page.shelves.first?.more != nil)
        #expect(page.shelves.count == 8)
    }

    @Test func `playlist lists its tracks`() throws {
        let page = Parser.page(try fixture("playlist"))
        #expect(page.header?.playlistID != nil)
        #expect(page.tracks.count == 25)
        #expect(page.tracks.allSatisfy { $0.duration != nil && !$0.artists.isEmpty && $0.artwork != nil })
    }

    @Test func `mixed search merges rows and names the artist`() throws {
        let page = Parser.page(try fixture("search"))
        #expect(page.shelves.count == 2)
        #expect(page.shelves[0].layout == .topResult)
        #expect(page.shelves[0].cards.first?.endpoint.kind == .artist)
        #expect(page.shelves[0].tracks.count == 3)
        #expect(page.shelves[0].tracks.allSatisfy { $0.artistLine == "Daft Punk" })
        #expect(page.shelves[1].items.count == 29)
    }

    @Test func `song search splits artists, album, and plays`() throws {
        let page = Parser.page(try fixture("search_songs"))
        let track = try #require(page.shelves.first?.tracks.first { $0.videoID == "khnokW3Mw24" })
        #expect(track.artists.map(\.text) == ["Daft Punk", "Julian Casablancas"])
        #expect(track.album?.text == "Random Access Memories")
        #expect(track.duration == 338)
        #expect(track.playCount == "1.2B plays")
        #expect(page.shelves.first?.continuation != nil)
    }

    @Test func `radio queue has tracks, lyrics, and a continuation`() throws {
        let queue = Parser.queue(try fixture("next"))
        #expect(queue.tracks.count == 50)
        #expect(queue.lyricsID?.hasPrefix("MPLYt") == true)
        #expect(queue.relatedID != nil)
        #expect(queue.continuation != nil)
        #expect(queue.tracks[0].artistLine == "Daft Punk")
    }

    @Test func `lyrics parse from both clients`() throws {
        #expect(Parser.timedLyrics(try fixture("timed"))?.lines.count == 112)
        let plain = try #require(Parser.plainLyrics(try fixture("lyrics")))
        #expect(plain.lines.first?.text == "Test line 1")
        #expect(!plain.isSynced)
    }

    @Test func `rich suggestions hold searches and matching items`() throws {
        let suggestions = Parser.suggestions(try fixture("suggest_rich"))
        #expect(suggestions.queries.count == 6)
        #expect(suggestions.items.count == 5)
    }

    @Test func `search offers filters, and a top artist offers shuffle and mix`() throws {
        let results = Parser.search(try fixture("search_chips"))
        #expect(results.filters.map(\.title) == [
            "Artists", "Songs", "Featured playlists", "Albums", "Videos", "Community playlists", "Episodes", "Profiles", "Podcasts",
        ])
        #expect(results.filters.allSatisfy { $0.params != nil && !$0.isSelected })
        #expect(results.places.map(\.title) == ["YT Music"])
        let top = try #require(results.page.shelves.first?.cards.first)
        #expect(top.title == "Daft Punk")
        #expect(top.subtitle == "Artist • 75.7M monthly audience")
        #expect(top.shuffleID?.hasPrefix("RDAO") == true)
        #expect(top.mixID?.hasPrefix("RDEM") == true)
        #expect(results.page.shelves.flatMap(\.tracks).contains { $0.kind == "Song" })
    }

    @Test func `song credits list everyone by role`() throws {
        let credits = Parser.credits(try fixture("credits"))
        #expect(credits.roles.map(\.title) == ["Performed by", "Written by", "Produced by", "Music metadata provided by"])
        #expect(credits.roles[1].names == ["Julian Casablancas", "Thomas Bangalter", "Guy-Manuel de Homem-Christo"])
    }

    @Test func `suggestions and moods parse`() throws {
        #expect(Parser.suggestions(try fixture("suggest")).queries.first == "daft punk")
        let moods = Parser.page(try fixture("moods"))
        #expect(moods.shelves.count == 2)
        #expect(moods.shelves[0].cards.allSatisfy { $0.endpoint.params != nil })
    }

    @Test func `home offers moods`() throws {
        let page = Parser.page(try fixture("home_chips"))
        #expect(page.chips.count > 5)
        #expect(page.chips.contains { $0.title == "Podcasts" })
        #expect(page.chips.allSatisfy { $0.endpoint.id == "FEmusic_home" && $0.endpoint.params != nil && !$0.isSelected })
    }

    @Test func `charts list their countries`() throws {
        let page = Parser.page(try fixture("charts"))
        #expect(page.country == "IN")
        #expect(page.countries.count > 50)
        #expect(page.countries.contains("ZZ"))
    }

    @Test func `a radio can be tuned, and leads to comments`() throws {
        let queue = Parser.queue(try fixture("next_chips"))
        #expect(queue.tunings.prefix(4).map(\.title) == ["All", "Popular", "Discover", "Deep cuts"])
        #expect(queue.commentsToken != nil)
        #expect(queue.relatedID?.hasPrefix("MPTRt") == true)
    }

    @Test func `comments keep the page's order`() throws {
        let page = Parser.comments(try fixture("comments"))
        #expect(page.count == "2.4M")
        #expect(page.comments.count == 20)
        #expect(page.comments[0].likeCount == "432K")
        #expect(page.comments[0].repliesToken != nil)
        #expect(page.comments.allSatisfy { !$0.author.isEmpty && !$0.text.isEmpty })
        #expect(page.orders.map(\.title) == ["Top", "Newest"])
        #expect(page.continuation != nil)
    }

    @Test(arguments: [("4:36", 276.0), ("1:02:03", 3723), ("0:09", 9)])
    func `durations parse`(text: String, expected: Double) { #expect(Parser.seconds(text) == expected) }

    @Test(arguments: ["2013", "13 songs", "4:3", ""])
    func `other text is not a duration`(text: String) { #expect(Parser.seconds(text) == nil) }

    @Test func `artwork resizes only on Google's image hosts`() throws {
        let google = Artwork(url: try #require(URL(string: "https://lh3.googleusercontent.com/abc=w60-h60-l90-rj")), aspectRatio: 1)
        #expect(google.url(pixels: 400).absoluteString == "https://lh3.googleusercontent.com/abc=w400-h400-p-l90-rj")
        let video = Artwork(url: try #require(URL(string: "https://i.ytimg.com/vi/x/hq.jpg?sqp=abc")), aspectRatio: 1.78)
        #expect(video.url(pixels: 120) == video.url)
        #expect(video.url(pixels: 400).lastPathComponent == "hq720.jpg")
    }
}

struct SessionTests {
    private func cookie(_ name: String, _ value: String, domain: String) throws -> HTTPCookie {
        try #require(HTTPCookie(properties: [.name: name, .value: value, .domain: domain, .path: "/"]))
    }

    @Test func `credentials need a session cookie and ignore other sites`() throws {
        #expect(SessionCredentials(cookies: [try cookie("PREF", "x", domain: ".youtube.com")]) == nil)
        #expect(SessionCredentials(cookies: [try cookie("SAPISID", "x", domain: ".notyoutube.com")]) == nil)
        let session = try #require(SessionCredentials(cookies: [
            cookie("SAPISID", "secret", domain: ".youtube.com"), cookie("OTHER", "leak", domain: ".google.com"),
        ]))
        #expect(session.cookieHeader == "SAPISID=secret")
    }

    @Test func `authorization matches a known hash`() throws {
        let session = try #require(SessionCredentials(cookies: [cookie("SAPISID", "abc", domain: ".youtube.com")]))
        // printf '1000 abc https://music.youtube.com' | shasum
        let header = session.authorization(origin: "https://music.youtube.com", at: Date(timeIntervalSince1970: 1000))
        #expect(header == "SAPISIDHASH 1000_8640d4ab579b2bf127293e0c58d18813f9483ba8")
    }
}

/// Talks to the real service. Run with `LIVE=1 swift test`.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE"] != nil))
struct LiveTests {
    let client = InnertubeClient(region: "US")

    @Test func `home, continuation, and queue load`() async throws {
        let home = try await client.page(BrowseEndpoint(id: "FEmusic_home"))
        #expect(!home.shelves.isEmpty)
        let more = try await client.morePage(try #require(home.continuation))
        #expect(!more.shelves.isEmpty)
    }

    @Test func `every search filter returns results, and longer lists continue`() async throws {
        let everything = try await client.search("radiohead")
        #expect(everything.filters.count >= 5)
        for filter in everything.filters {
            let page = try await client.search("radiohead", params: filter.params).page
            #expect(!page.shelves.flatMap(\.items).isEmpty, "\(filter.title)")
            if filter.title == "Songs" {
                let token = try #require(page.shelves.first?.continuation)
                #expect(try await !client.moreItems(token, inSearch: true).items.isEmpty)
            }
        }
    }

    @Test func `suggestions and credits load`() async throws {
        #expect(try await !client.suggestions(for: "daft pu").queries.isEmpty)
        #expect(try await client.credits(for: "khnokW3Mw24").roles.contains { $0.title == "Written by" })
    }

    @Test func `radio continues`() async throws {
        let queue = try await client.radio(for: "khnokW3Mw24")
        #expect(queue.tracks.count > 10)
        #expect(try await !client.moreQueue(try #require(queue.continuation)).tracks.isEmpty)
    }

    @Test func `synced lyrics have timestamps`() async throws {
        let lyrics = try await client.lyrics(for: "khnokW3Mw24")
        #expect(lyrics?.isSynced == true)
    }

    @Test func `moods, chart countries, tuned radio, related, and comments load`() async throws {
        let home = try await client.page(BrowseEndpoint(id: "FEmusic_home"))
        let mood = try #require(home.chips.first { $0.title != "Podcasts" })
        let moody = try await client.page(mood.endpoint)
        #expect(!moody.shelves.isEmpty)
        #expect(moody.chips.first(where: \.isSelected)?.title == mood.title)
        #expect(try await client.charts(country: "JP").country == "JP")

        let queue = try await client.radio(for: "dQw4w9WgXcQ")
        let tuned = try await client.radio(tunedTo: try #require(queue.tunings.first { $0.title == "Deep cuts" }))
        #expect(tuned.tracks.count > 10)
        #expect(try await !client.page(BrowseEndpoint(id: try #require(queue.relatedID))).shelves.isEmpty)

        let comments = try await client.comments(try #require(queue.commentsToken))
        #expect(!comments.comments.isEmpty)
        #expect(try await !client.comments(try #require(comments.continuation)).comments.isEmpty)
        let replies = try await client.comments(try #require(comments.comments.lazy.compactMap(\.repliesToken).first))
        #expect(!replies.comments.isEmpty)
        #expect(try await !client.comments(try #require(comments.orders.last).token).comments.isEmpty)
    }

    @Test func `a show opens and plays`() async throws {
        let podcasts = try await client.page(BrowseEndpoint(id: "FEmusic_non_music_audio"))
        let show = try #require(podcasts.shelves.lazy.flatMap(\.cards).first)
        let page = try await client.page(show.endpoint)
        #expect(!page.tracks.isEmpty)
        #expect(try await !client.queue(playlistID: try #require(page.header?.playlistID)).tracks.isEmpty)
    }

    @Test(arguments: ["FEmusic_explore", "FEmusic_charts", "FEmusic_new_releases", "FEmusic_moods_and_genres"])
    func `browse pages load`(id: String) async throws {
        #expect(try await !client.page(BrowseEndpoint(id: id)).shelves.isEmpty)
    }
}
