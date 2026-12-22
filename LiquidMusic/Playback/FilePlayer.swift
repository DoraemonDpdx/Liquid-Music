import AppKit
import AVFoundation
import InnertubeKit
import MediaPlayer

/// Plays saved songs from the disk, with no page and no connection.
/// It reports the same events as ``PlaybackEngine``, so ``Player`` treats both alike.
final class FilePlayer: NSObject {
    var onEvent: (PlaybackEngine.Event) -> Void = { _ in }

    private var player: AVAudioPlayer?
    private var track: Track?
    private var volume = 1.0
    private var rate = 1.0
    private var reporting: Task<Void, Never>?
    private var commands: [(MPRemoteCommand, Any)] = []

    /// Returns false when the file can't be played.
    func load(_ track: Track, from file: URL) -> Bool {
        stop()
        guard let player = try? AVAudioPlayer(contentsOf: file) else { return false }
        player.enableRate = true
        player.rate = Float(rate)
        player.volume = Self.gain(volume)
        player.delegate = self
        self.player = player
        self.track = track
        takeMediaKeys()
        play()
        return true
    }

    func play() {
        guard let player else { return }
        player.play()
        report()
        reporting?.cancel()
        reporting = Task { [weak self] in
            while (try? await Task.sleep(for: .milliseconds(250))) != nil { self?.report() }
        }
    }

    func pause() {
        reporting?.cancel()
        player?.pause()
        report()
    }

    func stop() {
        reporting?.cancel()
        player?.stop()
        player = nil
        track = nil
        for (command, target) in commands { command.removeTarget(target) }
        if !commands.isEmpty { MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }
        commands = []
    }

    func seek(to time: TimeInterval) {
        player?.currentTime = time
        report()
    }

    func setVolume(_ volume: Double) {
        self.volume = volume
        player?.volume = Self.gain(volume)
    }

    func setRate(_ rate: Double) {
        self.rate = rate
        player?.rate = Float(rate)
        report()
    }

    private static func gain(_ volume: Double) -> Float { Float(volume) }

    private func report() {
        guard let player, let track else { return }
        onEvent(.state(PlaybackEngine.State(
            videoID: track.videoID, isAd: false, time: player.currentTime, duration: player.duration,
            isPaused: !player.isPlaying, isBuffering: false
        )))
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo?[MPNowPlayingInfoPropertyElapsedPlaybackTime] = player.currentTime
        center.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] = player.isPlaying ? rate : 0
        center.playbackState = player.isPlaying ? .playing : .paused
    }

    // MARK: Media keys and Control Center

    private func takeMediaKeys() {
        guard let track, let player else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artistLine,
            MPMediaItemPropertyAlbumTitle: track.album?.text ?? "",
            MPMediaItemPropertyPlaybackDuration: player.duration,
        ]
        let center = MPRemoteCommandCenter.shared()
        let actions: [(MPRemoteCommand, PlaybackEngine.Event)] = [
            (center.playCommand, .play), (center.pauseCommand, .pause),
            (center.nextTrackCommand, .next), (center.previousTrackCommand, .previous),
        ]
        commands = actions.map { command, event in
            (command, command.addTarget { [weak self] _ in
                MainActor.assumeIsolated { self?.onEvent(event) }
                return .success
            })
        }
        commands.append((center.togglePlayPauseCommand, center.togglePlayPauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.onEvent(self?.player?.isPlaying == true ? .pause : .play) }
            return .success
        }))
        commands.append((center.changePlaybackPositionCommand, center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let time = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime else { return .commandFailed }
            MainActor.assumeIsolated { self?.onEvent(.seek(time)) }
            return .success
        }))
        guard let url = track.artwork?.url(pixels: 544) else { return }
        Task { [weak self] in
            guard let image = await ImageStore.shared.image(url, maxPixels: 544), self?.track == track else { return }
            let picture = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
            MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPMediaItemPropertyArtwork] = Self.artwork(picture)
        }
    }

    /// The system asks for the picture on a thread of its own.
    private nonisolated static func artwork(_ image: NSImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}

extension FilePlayer: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            guard let track, self.player?.isPlaying == false else { return }
            reporting?.cancel()
            onEvent(.ended(videoID: track.videoID))
        }
    }
}
