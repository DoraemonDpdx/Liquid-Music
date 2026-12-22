import Foundation
import Testing
@testable import InnertubeKit

struct PlayQueueTests {
    private func tracks(_ ids: String...) -> [Track] { ids.map { Track(videoID: $0, title: $0) } }
    private func order(_ queue: PlayQueue) -> String { queue.entries.map(\.track.videoID).joined() }

    @Test func `starts at the chosen track even when earlier ones are unplayable`() {
        var list = tracks("a", "b", "c")
        list[0].isPlayable = false
        var queue = PlayQueue()
        queue.replace(with: list, startingAt: 2)
        #expect(order(queue) == "bc")
        #expect(queue.current?.track.videoID == "c")
    }

    @Test func `stops at the end unless repeating`() {
        var queue = PlayQueue()
        queue.replace(with: tracks("a", "b"), startingAt: 1)
        #expect(queue.advance(skipping: false) == nil)
        #expect(queue.current?.track.videoID == "b")
        queue.repeatMode = .all
        #expect(queue.advance(skipping: false)?.track.videoID == "a")
    }

    @Test func `repeat one replays on finish but not on skip`() {
        var queue = PlayQueue()
        queue.replace(with: tracks("a", "b"))
        queue.repeatMode = .one
        #expect(queue.advance(skipping: false)?.track.videoID == "a")
        #expect(queue.advance(skipping: true)?.track.videoID == "b")
    }

    @Test func `shuffle keeps the current track and undoes cleanly`() {
        var queue = PlayQueue()
        queue.replace(with: tracks("a", "b", "c", "d", "e"), startingAt: 2)
        queue.setShuffled(true)
        #expect(queue.index == 0)
        #expect(queue.current?.track.videoID == "c")
        queue.playNext(tracks("x"))
        #expect(queue.entries[1].track.videoID == "x")
        queue.append(tracks("z"))
        queue.setShuffled(false)
        #expect(order(queue) == "abcxdez")
        #expect(queue.current?.track.videoID == "c")
    }

    @Test func `moving matches onMove semantics`() {
        var queue = PlayQueue()
        queue.replace(with: tracks("a", "b", "c", "d"))
        queue.moveUpcoming(from: [0], to: 3)
        #expect(order(queue) == "acdb")
        queue.moveUpcoming(from: [2], to: 0)
        #expect(order(queue) == "abcd")
    }

    @Test func `removing earlier entries keeps the current one`() {
        var queue = PlayQueue()
        queue.replace(with: tracks("a", "b", "c"), startingAt: 1)
        queue.remove(queue.entries[0].id)
        queue.remove(queue.entries[0].id)
        #expect(order(queue) == "bc")
        #expect(queue.current?.track.videoID == "b")
    }

    @Test func `an empty queue is inert`() {
        var queue = PlayQueue()
        #expect(queue.advance(skipping: true) == nil)
        #expect(queue.upcoming.isEmpty)
        queue.append(tracks("a"))
        #expect(queue.current?.track.videoID == "a")
    }

    @Test func `new autoplay music leaves the listener's choices alone`() {
        var queue = PlayQueue()
        queue.replace(with: [Track(videoID: "a", title: "a")])
        queue.append([Track(videoID: "b", title: "b")], isAutomatic: true)
        queue.playNext([Track(videoID: "c", title: "c")])
        queue.replaceAutomatic(with: [Track(videoID: "d", title: "d")])
        #expect(queue.entries.map(\.track.videoID) == ["a", "c", "d"])
        queue.clearUpcoming()
        #expect(queue.entries.map(\.track.videoID) == ["a"])
        #expect(queue.current?.track.videoID == "a")
    }
}
