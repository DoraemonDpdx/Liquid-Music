import Foundation

/// The ordered list of what plays, independent of how it plays.
public struct PlayQueue: Sendable {
    public enum RepeatMode: String, CaseIterable, Sendable { case off, all, one }

    /// The same track can be queued twice, so entries have their own identity.
    public struct Entry: Identifiable, Hashable, Sendable {
        public let id: UUID
        public let track: Track
        /// Added by autoplay, not by the listener.
        public let isAutomatic: Bool

        public init(_ track: Track, isAutomatic: Bool = false) {
            id = UUID()
            self.track = track
            self.isAutomatic = isAutomatic
        }
    }

    public private(set) var entries: [Entry] = []
    public private(set) var index: Int?
    public private(set) var isShuffled = false
    public var repeatMode: RepeatMode = .off
    /// Order before shuffling, so turning shuffle off restores it.
    private var originalOrder: [Entry.ID] = []

    public init() {}

    public var current: Entry? { index.map { entries[$0] } }
    public var upcoming: ArraySlice<Entry> { entries[((index ?? -1) + 1)...] }
    public var hasPrevious: Bool { (index ?? 0) > 0 }

    /// Replaces the queue. Unplayable tracks are dropped.
    public mutating func replace(with tracks: [Track], startingAt start: Int? = nil, shuffled: Bool = false) {
        let wanted = start.flatMap { tracks.indices.contains($0) ? tracks[$0] : nil }
        let precedingPlayable = start.map { tracks.prefix($0).count(where: \.isPlayable) } ?? 0
        entries = tracks.filter(\.isPlayable).map { Entry($0) }
        originalOrder = entries.map(\.id)
        isShuffled = false
        guard !entries.isEmpty else { index = nil; return }
        index = min(wanted == nil ? 0 : precedingPlayable, entries.count - 1)
        if shuffled {
            if wanted == nil { index = entries.indices.randomElement() }
            setShuffled(true)
        }
    }

    /// The entry after the current one. A finished track repeats under `.one`; a skipped track doesn't.
    @discardableResult
    public mutating func advance(skipping: Bool) -> Entry? {
        guard let index else { return nil }
        if repeatMode == .one, !skipping { return current }
        if index + 1 < entries.count {
            self.index = index + 1
        } else if repeatMode == .all {
            self.index = 0
        } else {
            return nil
        }
        return current
    }

    @discardableResult
    public mutating func goBack() -> Entry? {
        guard let index, index > 0 else { return nil }
        self.index = index - 1
        return current
    }

    @discardableResult
    public mutating func jump(to id: Entry.ID) -> Entry? {
        guard let target = entries.firstIndex(where: { $0.id == id }) else { return nil }
        index = target
        return current
    }

    public mutating func append(_ tracks: [Track], isAutomatic: Bool = false) {
        insert(tracks, at: entries.count, isAutomatic: isAutomatic)
    }

    /// Swaps what autoplay lined up for something else. What the listener queued stays.
    public mutating func replaceAutomatic(with tracks: [Track]) {
        for entry in upcoming where entry.isAutomatic { remove(entry.id) }
        append(tracks, isAutomatic: true)
    }

    /// Forgets everything after the current track.
    public mutating func clearUpcoming() {
        for entry in upcoming { remove(entry.id) }
    }

    public mutating func playNext(_ tracks: [Track]) {
        insert(tracks, at: (index ?? -1) + 1)
    }

    private mutating func insert(_ tracks: [Track], at position: Int, isAutomatic: Bool = false) {
        let new = tracks.filter(\.isPlayable).map { Entry($0, isAutomatic: isAutomatic) }
        guard !new.isEmpty else { return }
        let anchor = position > 0 ? entries[position - 1].id : nil
        entries.insert(contentsOf: new, at: position)
        let slot = position == entries.count - new.count
            ? originalOrder.count
            : anchor.flatMap(originalOrder.firstIndex).map { $0 + 1 } ?? 0
        originalOrder.insert(contentsOf: new.map(\.id), at: slot)
        if index == nil { index = 0 }
    }

    /// Removes an upcoming or past entry. The current entry stays.
    public mutating func remove(_ id: Entry.ID) {
        guard let target = entries.firstIndex(where: { $0.id == id }), target != index else { return }
        entries.remove(at: target)
        originalOrder.removeAll { $0 == id }
        if let index, target < index { self.index = index - 1 }
    }

    /// Reorders within `upcoming`. Offsets are relative to it, as `onMove` reports them.
    public mutating func moveUpcoming(from source: IndexSet, to destination: Int) {
        var tail = Array(upcoming)
        let moved = source.map { tail[$0] }
        let slot = destination - source.count(where: { $0 < destination })
        for offset in source.reversed() { tail.remove(at: offset) }
        tail.insert(contentsOf: moved, at: slot)
        entries.replaceSubrange(((index ?? -1) + 1)..., with: tail)
        if !isShuffled { originalOrder = entries.map(\.id) }
    }

    public mutating func setShuffled(_ shuffled: Bool) {
        guard shuffled != isShuffled else { return }
        isShuffled = shuffled
        let playing = current
        if shuffled {
            var rest = entries.filter { $0.id != playing?.id }
            rest.shuffle()
            entries = (playing.map { [$0] } ?? []) + rest
        } else {
            let byID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
            entries = originalOrder.compactMap { byID[$0] }
        }
        index = playing.flatMap { entry in entries.firstIndex { $0.id == entry.id } }
    }
}
