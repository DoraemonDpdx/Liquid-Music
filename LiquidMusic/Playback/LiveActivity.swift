import ActivityKit
import AppKit
import InnertubeKit
import Observation

/// Keeps a Live Activity in step with the player. Macs before macOS 27.3 have none.
final class LiveActivity {
    static let key = "showsLiveActivity"
    static let shared = LiveActivity()

    static var isSupported: Bool { if #available(macOS 27.3, *) { true } else { false } }

    private var watching: Task<Void, Never>?
    private var pausing: Task<Void, Never>?
    private var cover: (videoID: String, data: Data?)?

    private var isOn: Bool { UserDefaults.standard.object(forKey: Self.key) as? Bool ?? true }

    func start(following player: Player) {
        guard #available(macOS 27.3, *), watching == nil else { return }
        PlaybackRemote.perform = { [weak player] command in
            guard let player else { return }
            switch command {
            case .toggle: player.togglePlayback()
            case .next: player.skipForward()
            case .previous: player.skipBack()
            }
        }
        watching = Task { [weak self, weak player] in
            // Left behind if the app crashed.
            await self?.end()
            let changes = Observations { [weak player] in
                (player?.current, player?.isPlaying ?? false, player?.isAd ?? false, player?.duration, player?.time ?? 0)
            }
            var shown: PlaybackActivity.ContentState?
            var shownID: String?
            for await (track, isPlaying, isAd, duration, time) in changes {
                guard let self else { return }
                guard let track, isOn else {
                    if shown != nil { await end() }
                    (shown, shownID) = (nil, nil)
                    continue
                }
                let state = await state(of: track, isPlaying: isPlaying, isAd: isAd, duration: duration, time: time)
                if track.videoID == shownID, let shown, !Self.differs(state, from: shown) { continue }
                (shown, shownID) = (state, track.videoID)
                await show(state)
            }
        }
    }

    /// Turning the setting off takes effect at once.
    func settingChanged() { if !isOn { Task { await end() } } }

    func end() async {
        pausing?.cancel()
        await Self.endAll()
    }

    /// Off the main thread, which is waiting for this while the app quits.
    @concurrent nonisolated static func endAll() async {
        guard #available(macOS 27.3, *) else { return }
        for activity in Activity<PlaybackActivity>.activities { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    @available(macOS 27.3, *)
    private func show(_ state: PlaybackActivity.ContentState) async {
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity = Activity<PlaybackActivity>.activities.first {
            await activity.update(content)
        } else if state.isPlaying, ActivityAuthorizationInfo().areActivitiesEnabled {
            // It fails where the user has turned Live Activities off. The song plays on either way.
            _ = try? Activity.request(attributes: PlaybackActivity(), content: content)
        }
        pausing?.cancel()
        if !state.isPlaying {
            // Music left paused gives the menu bar its space back.
            pausing = Task { [weak self] in
                guard (try? await Task.sleep(for: .seconds(600))) != nil else { return }
                await self?.end()
            }
        }
    }

    @available(macOS 27.3, *)
    private func state(of track: Track, isPlaying: Bool, isAd: Bool, duration: Double?, time: Double) async -> PlaybackActivity.ContentState {
        if cover?.videoID != track.videoID { cover = (track.videoID, await Self.cover(for: track)) }
        let began = Date.now.addingTimeInterval(-time)
        let length = duration.flatMap { $0 > 0 ? $0 : nil }
        return PlaybackActivity.ContentState(
            title: isAd ? "Advertisement" : String(track.title.prefix(120)), artist: String(track.artistLine.prefix(120)), isPlaying: isPlaying,
            began: length == nil ? nil : began, ends: length.map(began.addingTimeInterval), progress: length.map { time / $0 } ?? 0,
            cover: cover?.data
        )
    }

    /// The bar moves by itself, so only a jump in time counts.
    @available(macOS 27.3, *)
    private static func differs(_ new: PlaybackActivity.ContentState, from old: PlaybackActivity.ContentState) -> Bool {
        if (new.title, new.artist, new.isPlaying, new.cover) != (old.title, old.artist, old.isPlaying, old.cover) { return true }
        guard let end = new.ends, let oldEnd = old.ends else { return (new.ends == nil) != (old.ends == nil) }
        return new.isPlaying ? abs(end.timeIntervalSince(oldEnd)) > 2 : abs(new.progress - old.progress) > 0.01
    }

    /// Small enough for an update, which may hold 4 KB in all.
    private static func cover(for track: Track) async -> Data? {
        guard let url = track.artwork?.url(pixels: 120), let image = await ImageStore.shared.image(url, maxPixels: 64) else { return nil }
        let bitmap = NSBitmapImageRep(cgImage: image)
        for quality in [0.7, 0.5, 0.3, 0.15] {
            if let data = bitmap.representation(using: .jpeg, properties: [.compressionFactor: quality]), data.count <= 2000 { return data }
        }
        return nil
    }
}
