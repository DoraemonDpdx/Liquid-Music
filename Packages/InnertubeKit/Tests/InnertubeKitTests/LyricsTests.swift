import Foundation
import Testing
@testable import InnertubeKit

struct LyricsDocumentTests {
    private func lines(_ body: String) -> [Lyrics.Line] {
        TTMLParser.lines(in: #"<tt xmlns="http://www.w3.org/ns/ttml" xmlns:ttm="http://www.w3.org/ns/ttml#metadata"><head><metadata><ttm:title>Not a line</ttm:title></metadata></head><body><div>"# + body + "</div></body></tt>")
    }

    @Test func `words keep their spacing and syllables stay joined`() throws {
        let line = try #require(lines(#"<p begin="27.395" end="30"><span begin="27.395" end="27.5">One</span> <span begin="1:27.5" end="1:28">sylla</span><span begin="1:28" end="1:29">ble</span></p>"#).first)
        #expect(line.text == "One syllable")
        #expect(line.start == 27.395)
        #expect(line.words.map(\.text) == ["One ", "sylla", "ble"])
        #expect(line.words[1].start == 87.5)
    }

    @Test func `spaces inside spans and line breaks between them count once`() {
        let line = lines("<p begin=\"1\" end=\"3\">\n  <span begin=\"1\" end=\"2\">One </span>\n  <span begin=\"2\" end=\"3\">two</span>\n</p>")
        #expect(line.first?.text == "One two")
        #expect(line.first?.words.map(\.text) == ["One ", "two "])
    }

    @Test func `backing vocals are kept and translations are not`() {
        let line = lines(#"<p begin="1" end="3"><span begin="1" end="2">Lead</span><span ttm:role="x-bg"><span begin="2" end="3">(back)</span></span><span ttm:role="x-translation">Übersetzt</span></p>"#)
        #expect(line.first?.text == "Lead (back)")
        #expect(line.first?.words.count == 2)
    }

    @Test func `lines without word timing still have a start`() {
        let line = lines(#"<p begin="00:00:05.500" end="00:00:07">A &amp; B</p>"#)
        #expect(line == [Lyrics.Line(text: "A & B", start: 5.5)])
    }

    @Test(arguments: [("27.395", 27.395), ("2:30.5", 150.5), ("1:02:03", 3723), ("1.5s", 1.5), ("500ms", 0.5)])
    func `times are read in every form`(text: String, expected: Double) {
        #expect(TTMLParser.seconds(text) == expected)
    }

    @Test func `LRC lines can repeat`() {
        let result = LRCParser.lines(in: "[ar:Someone]\n[00:10.50][01:00.00]Chorus\n[00:20.00]<00:20.00>Verse")
        #expect(result.map(\.text) == ["Chorus", "Verse", "Chorus"])
        #expect(result.map(\.start) == [10.5, 20, 60])
    }

    @Test func `Unison lyrics credit the service and the submitter`() throws {
        let json = try JSON(data: Data(##"{"data":{"format":"lrc","lyrics":"[00:01.00]Hi","submitter":{"keyId":"k","displayName":"Sam"}}}"##.utf8))
        let lyrics = try #require(LyricsFinder.unison(json, videoID: "v"))
        #expect(lyrics.isSynced)
        #expect(lyrics.credits.map(\.url.absoluteString) == ["https://unison.betterlyrics.org/song/v", "https://unison.betterlyrics.org/curator/k"])
        #expect(lyrics.credits.last?.text == "Submitted by Sam")
    }

    @Test func `Better Lyrics is asked with every field its cache needs`() throws {
        let track = Track(videoID: "v", title: "A & B", artists: [LinkedText(text: "X"), LinkedText(text: "Y")], album: LinkedText(text: "Z"), duration: 200)
        let url = try #require(LyricsFinder.url(.betterLyrics, for: track))
        #expect(url.query()?.hasPrefix("s=A%20%26%20B&a=X,%20Y&al=Z&d=200") == true)
        #expect(LyricsFinder.url(.betterLyrics, for: Track(videoID: "v", title: "A")) == nil)
    }
}

@Suite(.enabled(if: ProcessInfo.processInfo.environment["LIVE"] != nil))
struct LiveLyricsTests {
    private let blindingLights = Track(
        videoID: "J7p4bzqLvCw", title: "Blinding Lights", artists: [LinkedText(text: "The Weeknd")],
        album: LinkedText(text: "After Hours"), duration: 200
    )

    @Test func `Better Lyrics has word timing`() async throws {
        let lyrics = try #require(try await LyricsFinder(client: InnertubeClient()).lyrics(for: blindingLights, using: [.betterLyrics]))
        #expect(lyrics.credits.first?.text == "Lyrics from Better Lyrics")
        #expect(lyrics.lines.contains { $0.words.count > 3 })
    }

    @Test func `a track without album or length is completed first`() async throws {
        let bare = Track(videoID: blindingLights.videoID, title: "Blinding Lights", artists: [LinkedText(text: "The Weeknd")])
        let lyrics = try #require(try await LyricsFinder(client: InnertubeClient()).lyrics(for: bare, using: [.betterLyrics]))
        #expect(lyrics.credits.first?.text == "Lyrics from Better Lyrics")
    }

    @Test func `Unison answers by video`() async throws {
        let track = Track(videoID: "Ugr4KKK_SqY", title: "Explorer")
        let lyrics = try #require(try await LyricsFinder(client: InnertubeClient()).lyrics(for: track, using: [.unison]))
        #expect(lyrics.credits.count == 2)
        #expect(lyrics.hasWordTiming)
    }

    @Test func `with no services on, YouTube Music answers`() async throws {
        let track = Track(videoID: "khnokW3Mw24", title: "Instant Crush")
        let lyrics = try #require(try await LyricsFinder(client: InnertubeClient()).lyrics(for: track, using: []))
        #expect(lyrics.isSynced)
        #expect(lyrics.credits.isEmpty)
    }
}

struct RomanizerTests {
    @Test(arguments: [
        ("दिल", "dil"), ("तुम ही हो", "tum hi ho"), ("मैं", "main"), ("चाँद", "chand"),
        ("Привет", "Privet"), ("사랑", "salang"), ("你好", "ni hao"),
    ])
    func `other scripts are spelled in Latin letters`(text: String, expected: String) {
        #expect(Romanizer.romanize([text]) == [expected])
    }

    @Test func `kana anywhere makes kanji Japanese`() {
        #expect(Romanizer.romanize(["東京", "ありがとう"]) == ["toukyou", "arigatou"])
    }

    @Test func `Japanese is spelled the way it sounds`() {
        #expect(Romanizer.romanize(["だけだった", "完璧で嘘つきな君は"]) == ["dake datta", "kanpeki de usotsuki na kimi wa"])
    }

    @Test func `Latin lines need nothing`() {
        #expect(Romanizer.romanize(["Hello", "Déjà vu", "♪", ""]) == [nil, nil, nil, nil])
    }
}
