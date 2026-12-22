import AppKit
import InnertubeKit
import Observation

enum DownloadFormat: String, CaseIterable, Codable {
    case m4a, mp3
    static let key = "downloadFormat"
    static var current: Self { UserDefaults.standard.string(forKey: key).flatMap(Self.init) ?? .m4a }
    var title: String { self == .m4a ? "AAC" : "MP3" }
}

/// Songs saved into Music > Liquid Music, and the ones on their way there.
@Observable
final class DownloadLibrary {
    struct Item: Codable, Identifiable {
        let track: Track
        let fileName: String
        let size: Int
        let date: Date
        var id: String { track.videoID }
    }

    enum State: Equatable {
        case waiting
        case running(Double)
        case failed(String)
    }

    struct Job: Identifiable {
        let track: Track
        var state: State
        var id: String { track.videoID }
    }

    static let playsKey = "playsDownloads"
    static let acceptedKey = "acceptedDownloadTerms"
    private static let limit = 2

    /// Newest first.
    private(set) var items: [Item] = []
    private(set) var jobs: [Job] = []
    private(set) var problem: DownloadHelper.Problem?
    private var index: [String: Item] = [:]
    @ObservationIgnored private var running: [String: Task<Void, Never>] = [:]

    static let folder = URL.musicDirectory.resolvingSymlinksInPath().appending(path: "Liquid Music", directoryHint: .isDirectory)
    private static let support = URL.applicationSupportDirectory.appending(path: "Downloads", directoryHint: .isDirectory)
    private static let list = support.appending(path: "downloads.json")

    init() {
        try? FileManager.default.createDirectory(at: Self.support, withIntermediateDirectories: true)
        guard let data = try? Data(contentsOf: Self.list), let saved = try? JSONDecoder().decode([Item].self, from: data) else { return }
        items = saved
        reindex()
    }

    // MARK: Looking up

    var totalSize: Int { items.reduce(0) { $0 + $1.size } }
    var activeCount: Int { jobs.count { if case .failed = $0.state { false } else { true } } }

    func isDownloaded(_ track: Track) -> Bool { index[track.videoID] != nil }
    func state(of track: Track) -> State? { jobs.first { $0.id == track.videoID }?.state }

    /// Where a saved song is, if its file is still there.
    func file(for track: Track) -> URL? {
        guard let item = index[track.videoID] else { return nil }
        let url = Self.folder.appending(path: item.fileName)
        return FileManager.default.isReadableFile(atPath: url.path) ? url : nil
    }

    /// Saved songs, with covers that show without a connection.
    var tracks: [Track] {
        items.map { item in
            var track = item.track
            let cover = Self.cover(of: item.id)
            if FileManager.default.fileExists(atPath: cover.path) { track.artwork = Artwork(url: cover, aspectRatio: track.artwork?.aspectRatio ?? 1) }
            return track
        }
    }

    /// Files can be moved or deleted in Finder.
    func refresh() async {
        let present = items.filter { FileManager.default.fileExists(atPath: Self.folder.appending(path: $0.fileName).path) }
        if present.count != items.count {
            items = present
            save()
        }
        problem = await DownloadHelper.problem()
    }

    // MARK: Changing

    func download(_ tracks: [Track]) {
        for track in tracks where track.isPlayable && file(for: track) == nil && running[track.videoID] == nil {
            jobs.removeAll { $0.id == track.videoID }
            jobs.append(Job(track: track, state: .waiting))
        }
        startNext()
    }

    func cancel(_ id: String) {
        running[id]?.cancel()
        jobs.removeAll { $0.id == id }
    }

    func cancelAll() {
        running.values.forEach { $0.cancel() }
        jobs = []
    }

    /// Puts the file in the Trash, so it can come back.
    func remove(_ track: Track) throws {
        guard let item = index[track.videoID] else { return }
        let url = Self.folder.appending(path: item.fileName)
        if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.trashItem(at: url, resultingItemURL: nil) }
        try? FileManager.default.removeItem(at: Self.cover(of: item.id))
        items.removeAll { $0.id == item.id }
        save()
    }

    func reveal(_ track: Track? = nil) {
        if let file = track.flatMap(file(for:)) {
            NSWorkspace.shared.activateFileViewerSelecting([file])
        } else {
            try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            NSWorkspace.shared.open(Self.folder)
        }
    }

    // MARK: Internals

    private func startNext() {
        while running.count < Self.limit, let index = jobs.firstIndex(where: { $0.state == .waiting }) {
            let track = jobs[index].track
            jobs[index].state = .running(0)
            running[track.videoID] = Task {
                await run(track)
                running[track.videoID] = nil
                startNext()
            }
        }
    }

    private func run(_ track: Track) async {
        do {
            let file = try await DownloadHelper.download(track.videoID, as: .current) { set(.running($0), for: track) }
            await saveCover(of: track)
            let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            var saved = track
            // Its place in a playlist means nothing here.
            saved.playlistItemID = nil
            items.removeAll { $0.id == track.videoID }
            items.insert(Item(track: saved, fileName: file.lastPathComponent, size: size, date: .now), at: 0)
            jobs.removeAll { $0.id == track.videoID }
            save()
        } catch where Task.isCancelled || error.isCancellation {
            // Cancelling already took it off the list.
        } catch {
            set(.failed(error.localizedDescription), for: track)
        }
    }

    private func set(_ state: State, for track: Track) {
        guard let index = jobs.firstIndex(where: { $0.id == track.videoID }), jobs[index].state != state else { return }
        jobs[index].state = state
    }

    private func saveCover(of track: Track) async {
        guard let url = track.artwork?.url(pixels: 544), let (data, _) = try? await URLSession.shared.data(from: url) else { return }
        try? data.write(to: Self.cover(of: track.videoID))
    }

    private static func cover(of id: String) -> URL { support.appending(path: id + ".image") }

    private func save() {
        reindex()
        try? JSONEncoder().encode(items).write(to: Self.list, options: .atomic)
    }

    private func reindex() { index = Dictionary(items.map { ($0.id, $0) }) { first, _ in first } }
}
