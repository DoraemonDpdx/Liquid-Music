import InnertubeKit
import SwiftUI

/// Songs saved on this Mac, and the ones on their way.
struct DownloadsView: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    private var library: DownloadLibrary { app.downloads }

    var body: some View {
        let tracks = library.tracks
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                header(tracks)
                if let problem = library.problem {
                    Label(problem.advice, systemImage: "exclamationmark.triangle.fill")
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frosted()
                        .padding(.horizontal, 24)
                }
                if !library.jobs.isEmpty { jobs }
                if !tracks.isEmpty {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(tracks.enumerated()), id: \.element.videoID) { index, track in
                            TrackRow(track: track, style: .full) { player.play(tracks, startingAt: index) }
                        }
                    }
                    .padding(.horizontal, 16)
                } else if library.jobs.isEmpty {
                    ContentUnavailableView {
                        Label("No downloads yet", systemImage: "arrow.down.circle")
                    } description: {
                        Text("Right-click a song and choose Download, or use the download button on an album or playlist. Saved songs play without a connection.")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                }
            }
            .padding(.vertical, 20)
        }
        .navigationTitle("Downloads")
        .toolbar(removing: .title)
        .task { await library.refresh() }
    }

    private func header(_ tracks: [Track]) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Downloads").font(.largeTitle.bold())
                if !tracks.isEmpty {
                    Text("\(tracks.count == 1 ? "1 song" : "\(tracks.count) songs") • \(library.totalSize.formatted(.byteCount(style: .file)))")
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            GlassEffectContainer(spacing: 4) {
                HStack(spacing: 10) {
                    if !tracks.isEmpty {
                        Button("Play", systemImage: "play.fill") { player.play(tracks) }.buttonStyle(.glassProminent)
                        Button("Shuffle", systemImage: "shuffle") { player.play(tracks, shuffled: true) }.buttonStyle(.glass).tint(nil)
                    }
                    Button("Show in Finder", systemImage: "folder") { library.reveal() }.buttonStyle(.glass).tint(nil)
                }
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .padding(.horizontal, 24)
    }

    private var jobs: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(library.activeCount > 0 ? "Downloading \(library.activeCount)" : "Didn’t finish").font(.headline)
                Spacer()
                Button(library.activeCount > 0 ? "Cancel All" : "Clear") { library.cancelAll() }
                    .buttonStyle(.glass).tint(nil).buttonBorderShape(.capsule)
            }
            LazyVStack(spacing: 12) {
                ForEach(library.jobs) { JobRow(job: $0, library: library) }
            }
        }
        .frosted()
        .padding(.horizontal, 24)
    }
}

private struct JobRow: View {
    let job: DownloadLibrary.Job
    let library: DownloadLibrary

    var body: some View {
        HStack(spacing: 12) {
            ArtworkView(artwork: job.track.artwork, width: 40, cornerRadius: 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(job.track.title).lineLimit(1)
                switch job.state {
                case .waiting: Text("Waiting").font(.callout).foregroundStyle(.secondary)
                case .running(0): Text("Starting…").font(.callout).foregroundStyle(.secondary)
                case .running(let progress) where progress < 1: ProgressView(value: progress).accessibilityLabel("Downloading \(job.track.title)")
                case .running: Text("Finishing up…").font(.callout).foregroundStyle(.secondary)
                case .failed(let reason): Text(reason).font(.callout).foregroundStyle(.secondary).lineLimit(2).help(reason)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if case .failed = job.state {
                Button("Try Again", systemImage: "arrow.clockwise") { library.download([job.track]) }.labelStyle(.iconOnly).help("Try Again")
            }
            Button("Cancel", systemImage: "xmark") { library.cancel(job.id) }.labelStyle(.iconOnly).help("Cancel")
        }
        .buttonStyle(.plain)
    }
}

/// The part of a song's menu about its saved copy.
struct DownloadItems: View {
    let track: Track
    @Environment(AppModel.self) private var app

    var body: some View {
        if app.downloads.isDownloaded(track) {
            Button("Show in Finder", systemImage: "folder") { app.downloads.reveal(track) }
            Button("Remove Download", systemImage: "trash") { app.removeDownload(track) }
        } else if let state = app.downloads.state(of: track), !state.hasFailed {
            Button("Cancel Download", systemImage: "xmark.circle") { app.downloads.cancel(track.videoID) }
        } else {
            Button("Download", systemImage: "arrow.down.circle") { app.download([track]) }
        }
    }
}

extension DownloadLibrary.State {
    var hasFailed: Bool { if case .failed = self { true } else { false } }
}

/// A row's small sign that a song is saved or on its way.
struct DownloadBadge: View {
    let track: Track
    @Environment(AppModel.self) private var app

    var body: some View {
        if app.downloads.isDownloaded(track) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
                .help("Downloaded")
                .accessibilityLabel("Downloaded")
        } else if let state = app.downloads.state(of: track), !state.hasFailed {
            Group {
                if case .running(let progress) = state { ProgressView(value: progress).progressViewStyle(.circular) } else { Image(systemName: "clock").font(.caption) }
            }
            .controlSize(.mini)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Downloading")
        }
    }
}

/// Saves every song on an album or playlist page.
struct DownloadAllButton: View {
    let tracks: [Track]
    @Environment(AppModel.self) private var app

    var body: some View {
        let missing = tracks.filter { $0.isPlayable && !app.downloads.isDownloaded($0) }
        let isBusy = missing.contains { app.downloads.state(of: $0)?.hasFailed == false }
        Button { app.download(missing) } label: {
            Label(missing.isEmpty ? "Downloaded" : isBusy ? "Downloading" : "Download", systemImage: missing.isEmpty ? "checkmark.circle" : "arrow.down.circle")
                .labelStyle(.iconOnly)
                .contentTransition(.symbolEffect(.replace))
        }
        .disabled(missing.isEmpty || isBusy)
        .help(missing.isEmpty ? "Downloaded" : missing.count == 1 ? "Download 1 song" : "Download \(missing.count) songs")
    }
}
