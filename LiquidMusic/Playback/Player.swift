import AppKit
import InnertubeKit
import Observation

/// What the interface sees: the queue, the transport, and where the current track is.
@Observable
final class Player {
    enum Status: Equatable {
        case stopped, loading, playing, paused
        case failed(String)
    }

    private(set) var queue = PlayQueue()
    private(set) var status: Status = .stopped
    private(set) var isAd = false
    /// Set while YouTube offers to skip the ad that is playing. The size is that of its button.
    private(set) var skipButton: CGRect?
    private(set) var features = PlayerFeatures()
    private(set) var sleepTimer: SleepTimer = .off
    /// Ways to steer the radio that autoplay draws from, and the one in use.
    private(set) var tunings: [RadioTuning] = []
    private(set) var tuning: RadioTuning?
    private(set) var time: TimeInterval = 0 { didSet { timeUpdated = .now } }
    @ObservationIgnored private var timeUpdated = Date.now
    private(set) var duration: TimeInterval?
    /// Keep going with similar music when the queue runs out.
    var autoplay = UserDefaults.standard.object(forKey: "autoplay") as? Bool ?? true {
        didSet { UserDefaults.standard.set(autoplay, forKey: "autoplay") }
    }
    var volume = UserDefaults.standard.object(forKey: "volume") as? Double ?? 0.8 {
        didSet {
            engine.setVolume(volume)
            files.setVolume(volume)
            UserDefaults.standard.set(volume, forKey: "volume")
        }
    }

    /// What the volume goes back to after muting.
    @ObservationIgnored private var volumeBeforeMute: Double?
    var isMuted: Bool { volume == 0 }

    func toggleMute() {
        if isMuted {
            volume = volumeBeforeMute ?? 0.5
        } else {
            volumeBeforeMute = volume
            volume = 0
        }
    }

    /// 1 is normal speed.
    var rate = UserDefaults.standard.object(forKey: "playbackRate") as? Double ?? 1 {
        didSet {
            engine.setRate(rate)
            files.setRate(rate)
            UserDefaults.standard.set(rate, forKey: "playbackRate")
        }
    }

    enum SleepTimer: Equatable {
        case off, endOfTrack
        case at(Date)
    }

    @ObservationIgnored private let engine = PlaybackEngine()
    @ObservationIgnored private let files = FilePlayer()
    /// Finds the saved copy of a song, if there is one to play.
    @ObservationIgnored var savedFile: (Track) -> URL? = { _ in nil }
    /// The current song comes from the disk, so YouTube's player has nothing to say about it.
    private(set) var isPlayingFile = false
    @ObservationIgnored private let client: InnertubeClient
    @ObservationIgnored private var continuation: String?
    /// Whether `continuation` leads to more similar music, rather than the rest of a playlist.
    @ObservationIgnored private var continuesRadio = false
    @ObservationIgnored private var starting: Task<Void, Never>?
    @ObservationIgnored private var extending: Task<Void, Never>?
    @ObservationIgnored private var consecutiveFailures = 0
    @ObservationIgnored private var sleeping: Task<Void, Never>?
    /// The page starts playing by itself once loaded, so a pause during loading has to be held.
    @ObservationIgnored private var holdsPause = false
    /// Reports from before a seek would make the scrubber jump back.
    @ObservationIgnored private var seekTarget: (time: TimeInterval, until: Date)?

    init(client: InnertubeClient) {
        self.client = client
        engine.setVolume(volume)
        engine.setRate(rate)
        files.setVolume(volume)
        files.setRate(rate)
        // Whichever isn't in use may still have something to report.
        engine.onEvent = { [weak self] in if self?.isPlayingFile == false { self?.handle($0) } }
        files.onEvent = { [weak self] in if self?.isPlayingFile == true { self?.handle($0) } }
    }

    var current: Track? { queue.current?.track }
    var isPlaying: Bool { status == .playing }
    var isLoading: Bool { status == .loading }
    var canSkip: Bool { current != nil && !isAd }

    /// The page reports a few times a second. This fills in between, for animation.
    func time(at date: Date) -> TimeInterval {
        guard isPlaying else { return time }
        return time + min(max(date.timeIntervalSince(timeUpdated), 0), 1) * (isAd ? 1 : rate)
    }

    // MARK: Starting playback

    func play(_ tracks: [Track], startingAt index: Int? = nil, shuffled: Bool = false) {
        cancelPending()
        queue.replace(with: tracks, startingAt: index, shuffled: shuffled)
        startCurrent()
    }

    /// Plays one track and follows it with its radio.
    func playRadio(from track: Track) {
        cancelPending()
        queue.replace(with: [track])
        startCurrent()
        if extending == nil { extendWithRadio() }
    }

    /// Plays a song from a link, inside its playlist when the link names one.
    func play(videoID: String, playlistID: String? = nil) {
        cancelPending()
        status = .loading
        starting = Task {
            do {
                let result = try await client.queue(videoID: videoID, playlistID: playlistID)
                try Task.checkCancellation()
                guard let index = result.tracks.firstIndex(where: { $0.videoID == videoID }) ?? result.tracks.indices.first else {
                    throw InnertubeError.unreadableResponse
                }
                queue.replace(with: result.tracks, startingAt: index)
                continuation = result.continuation
                startCurrent()
                if result.tracks.count == 1, extending == nil { extendWithRadio() }
            } catch where !error.isCancellation {
                status = .failed(error.localizedDescription)
            } catch {}
        }
    }

    /// Plays an album, playlist, or station by its identifier.
    func play(playlistID: String, shuffled: Bool = false) {
        cancelPending()
        status = .loading
        starting = Task {
            do {
                let result = try await client.queue(playlistID: playlistID)
                try Task.checkCancellation()
                guard !result.tracks.isEmpty else { throw InnertubeError.unreadableResponse }
                queue.replace(with: result.tracks, shuffled: shuffled)
                continuation = result.continuation
                startCurrent()
            } catch where !error.isCancellation {
                status = .failed(error.localizedDescription)
            } catch {}
        }
    }

    func playNext(_ track: Track) { playNext([track]) }
    func addToQueue(_ track: Track) { addToQueue([track]) }
    func playNext(_ tracks: [Track]) { enqueue { $0.playNext(tracks) } }
    func addToQueue(_ tracks: [Track]) { enqueue { $0.append(tracks) } }

    private func enqueue(_ change: (inout PlayQueue) -> Void) {
        let wasEmpty = queue.current == nil
        change(&queue)
        if wasEmpty { startCurrent() }
    }

    // MARK: Transport

    func togglePlayback() {
        switch status {
        case .playing, .loading: pause()
        case .paused: resume()
        case .stopped, .failed: startCurrent()
        }
    }

    func resume() {
        guard current != nil else { return }
        holdsPause = false
        if status == .paused {
            status = .playing
            startOutput()
        } else if status != .playing {
            startCurrent()
        }
    }

    func pause() {
        guard current != nil else { return }
        holdsPause = true
        status = .paused
        pauseOutput()
    }

    func skipForward() {
        guard canSkip else { return }
        consecutiveFailures = 0
        advance(skipping: true)
    }

    /// Restarts the track, or goes to the previous one near the start, like every other music app.
    func skipBack() {
        guard canSkip else { return }
        if time > 3 || !queue.hasPrevious {
            seek(to: 0)
        } else {
            queue.goBack()
            startCurrent()
        }
    }

    func seek(to target: TimeInterval) {
        guard !isAd, current != nil else { return }
        time = min(max(target, 0), duration ?? target)
        seekTarget = (time, Date.now.addingTimeInterval(2))
        if isPlayingFile { files.seek(to: time) } else { engine.seek(to: time) }
    }

    func seek(by change: TimeInterval) { seek(to: time + change) }

    func jump(to id: PlayQueue.Entry.ID) {
        guard queue.jump(to: id) != nil else { return }
        startCurrent()
    }

    // MARK: Player settings

    static let commonRates = [0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]
    /// What the player reports, or the usual ones until it has.
    var rates: [Double] { features.rates.isEmpty ? Self.commonRates : features.rates }

    func setVoiceBoost(_ isOn: Bool) {
        features.voiceBoost?.isOn = isOn
        engine.setVoiceBoost(isOn)
    }

    func setCaptions(_ isOn: Bool) {
        features.captions?.isOn = isOn
        engine.setCaptions(isOn)
    }

    func stats() async -> [String: String] { await engine.stats() }
    func debugText() async -> String? { await engine.debugText() }

    func setSleepTimer(minutes: Int) {
        sleepTimer = .at(.now.addingTimeInterval(Double(minutes) * 60))
        sleeping?.cancel()
        sleeping = Task {
            guard (try? await Task.sleep(for: .seconds(minutes * 60))) != nil else { return }
            sleepTimer = .off
            pause()
        }
    }

    func sleepAtEndOfTrack() {
        sleeping?.cancel()
        sleepTimer = .endOfTrack
    }

    func cancelSleepTimer() {
        sleeping?.cancel()
        sleepTimer = .off
    }

    /// Puts YouTube's Skip button over a place in the app's window, or away.
    func placeSkipButton(at target: CGRect?, in window: NSWindow?) {
        if let skipButton, let target, let window {
            engine.showSkipButton(skipButton, at: target, above: window)
        } else {
            engine.hideSkipButton()
        }
    }

    /// Puts YouTube's own picture over a place in the app's window.
    func placeVideo(at target: CGRect, in window: NSWindow) {
        engine.showVideo(at: target, takesClicks: isAd, above: window)
    }

    func hideVideo() { engine.hideVideo() }

    /// Saved songs have only their sound.
    var canShowVideo: Bool { current?.hasVideo == true && !isPlayingFile }

    // MARK: Queue

    func clearUpcoming() {
        extending?.cancel()
        extending = nil
        continuation = nil
        queue.clearUpcoming()
    }

    /// Changes what autoplay lines up. Songs the listener queued stay.
    func tune(to choice: RadioTuning) {
        guard choice != tuning else { return }
        let previous = tuning
        tuning = choice
        extending?.cancel()
        extending = Task {
            defer { if !Task.isCancelled { extending = nil } }
            guard let result = try? await client.radio(tunedTo: choice), !Task.isCancelled else {
                if !Task.isCancelled { tuning = previous }
                return
            }
            let kept = Set(queue.entries.prefix((queue.index ?? -1) + 1).map(\.track.videoID))
                .union(queue.upcoming.filter { !$0.isAutomatic }.map(\.track.videoID))
            queue.replaceAutomatic(with: result.tracks.filter { !kept.contains($0.videoID) })
            continuation = result.continuation
            continuesRadio = true
        }
    }

    func remove(_ id: PlayQueue.Entry.ID) { queue.remove(id) }
    func moveUpcoming(from source: IndexSet, to destination: Int) { queue.moveUpcoming(from: source, to: destination) }
    func toggleShuffle() { queue.setShuffled(!queue.isShuffled) }

    func setRepeat(_ mode: PlayQueue.RepeatMode) { queue.repeatMode = mode }

    func cycleRepeat() {
        queue.repeatMode = switch queue.repeatMode {
        case .off: .all
        case .all: .one
        case .one: .off
        }
    }

    /// Stops and forgets the page, so the next track uses the new sign-in state.
    func sessionChanged() {
        cancelPending()
        if status != .stopped { status = .stopped }
        time = 0
        endAd()
        files.stop()
        isPlayingFile = false
        engine.reset()
    }

    // MARK: Internals

    private func cancelPending() {
        starting?.cancel()
        extending?.cancel()
        extending = nil
        continuation = nil
        continuesRadio = false
        tunings = []
        tuning = nil
        consecutiveFailures = 0
    }

    private func startCurrent() {
        guard let track = current else {
            status = .stopped
            return
        }
        time = 0
        duration = track.duration
        endAd()
        seekTarget = nil
        holdsPause = false
        status = .loading
        let wasPlayingFile = isPlayingFile
        if let file = savedFile(track), files.load(track, from: file) {
            isPlayingFile = true
            features = PlayerFeatures()
            if !wasPlayingFile {
                engine.hideVideo()
                engine.stop()
            }
            // Its first report came before the switch.
            status = .playing
        } else {
            files.stop()
            isPlayingFile = false
            engine.load(track)
        }
        extendIfNeeded()
    }

    private func startOutput() { if isPlayingFile { files.play() } else { engine.play() } }
    private func pauseOutput() { if isPlayingFile { files.pause() } else { engine.pause() } }

    private func endAd() {
        if isAd { isAd = false }
        if skipButton != nil { skipButton = nil }
    }

    private func advance(skipping: Bool) {
        if queue.advance(skipping: skipping) != nil {
            startCurrent()
        } else if autoplay, extending != nil || current != nil {
            // The end arrived before more music did.
            status = .loading
            pauseOutput()
            if extending == nil { extendWithRadio() }
            let pending = extending
            starting = Task {
                await pending?.value
                guard !Task.isCancelled else { return }
                if queue.advance(skipping: skipping) != nil { startCurrent() } else { finish() }
            }
        } else {
            finish()
        }
    }

    /// Stops at the end of a track, with the next one ready for whenever play is pressed.
    private func sleep() {
        sleepTimer = .off
        queue.advance(skipping: true)
        finish()
    }

    private func finish() {
        if isPlayingFile { files.stop() } else { engine.stop() }
        status = .stopped
        time = 0
    }

    private func extendIfNeeded() {
        guard extending == nil, queue.upcoming.count < 3, queue.repeatMode == .off else { return }
        if let token = continuation {
            continuation = nil
            extend(isRadio: continuesRadio) { [client] in try await client.moreQueue(token) }
        } else if queue.upcoming.isEmpty, autoplay {
            extendWithRadio()
        }
    }

    private func extendWithRadio() {
        guard let last = queue.entries.last?.track else { return }
        extend(isRadio: true) { [client] in try await client.radio(for: last.videoID) }
    }

    private func extend(isRadio: Bool, _ load: @escaping () async throws -> WatchQueue) {
        extending = Task {
            defer { if !Task.isCancelled { extending = nil } }
            guard let result = try? await load(), !Task.isCancelled else { return }
            let known = Set(queue.entries.map(\.track.videoID))
            queue.append(result.tracks.filter { !known.contains($0.videoID) }, isAutomatic: isRadio)
            continuation = result.continuation
            continuesRadio = isRadio
            if isRadio, !result.tunings.isEmpty {
                tunings = result.tunings
                tuning = tunings.first
            }
        }
    }

    private func handle(_ event: PlaybackEngine.Event) {
        switch event {
        case .state(let state): update(state)
        case .ended(let id):
            guard id == current?.videoID else { return }
            endAd()
            if sleepTimer == .endOfTrack { sleep() } else { advance(skipping: false) }
        case .failed(let id, let reason):
            guard id == current?.videoID else { return }
            fail(reason ?? "This track can’t be played.")
        case .features(let new): if features != new { features = new }
        case .play: resume()
        case .pause: pause()
        case .next: skipForward()
        case .previous: skipBack()
        case .seek(let time): seek(to: time)
        }
    }

    private func update(_ state: PlaybackEngine.State) {
        // Ignore the previous track's last reports, and anything after stopping.
        guard state.videoID == current?.videoID, status != .stopped else { return }
        if case .failed = status { return }

        if isAd != state.isAd { isAd = state.isAd }
        if skipButton != state.skipButton { skipButton = state.skipButton }
        if holdsPause, !state.isPaused { pauseOutput() }
        // A freshly loaded page doesn't always start by itself.
        if status == .loading, state.isPaused { startOutput() }
        let new: Status = holdsPause ? .paused : state.isPaused ? (status == .loading ? .loading : .paused) : state.isBuffering ? .loading : .playing
        if status != new { status = new }
        if new == .playing, !state.isAd { consecutiveFailures = 0 }

        if let seekTarget {
            guard abs(state.time - seekTarget.time) < 2 || Date.now > seekTarget.until else { return }
            self.seekTarget = nil
        }
        time = state.time
        if let length = state.duration { duration = length }
    }

    /// Skips a broken track, but gives up after three so a lost connection doesn't burn the queue.
    private func fail(_ reason: String) {
        consecutiveFailures += 1
        if consecutiveFailures < 3, !queue.upcoming.isEmpty {
            queue.advance(skipping: true)
            startCurrent()
        } else {
            status = .failed(reason)
        }
    }
}

extension Error {
    var isCancellation: Bool { self is CancellationError || (self as? URLError)?.code == .cancelled }
}
