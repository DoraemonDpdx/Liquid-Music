import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct ActivityExtension: WidgetBundle {
    var body: some Widget { PlaybackActivityWidget() }
}

/// The current song in the menu bar, or around the notch on Macs with a Dynamic Island.
struct PlaybackActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PlaybackActivity.self) { context in
            HStack(spacing: 14) {
                Cover(state: context.state, size: 52)
                VStack(alignment: .leading, spacing: 6) {
                    SongText(state: context.state)
                    SongProgress(state: context.state)
                }
                Controls(state: context.state)
            }
            .padding(14)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Cover(state: context.state, size: 52) }
                DynamicIslandExpandedRegion(.center) { SongText(state: context.state) }
                DynamicIslandExpandedRegion(.trailing) { Bars(state: context.state).font(.title3) }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        SongProgress(state: context.state)
                        Controls(state: context.state)
                    }
                }
            } compactLeading: {
                Cover(state: context.state, size: 20)
            } compactTrailing: {
                Bars(state: context.state)
            } minimal: {
                Cover(state: context.state, size: 20)
            }
        }
    }
}

private struct Cover: View {
    let state: PlaybackActivity.ContentState
    let size: CGFloat

    var body: some View {
        Group {
            if let image = state.cover.flatMap(NSImage.init(data:)) {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "music.note").frame(maxWidth: .infinity, maxHeight: .infinity).background(.quaternary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size / 6))
        .accessibilityHidden(true)
    }
}

private struct SongText: View {
    let state: PlaybackActivity.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(state.title).font(.headline).lineLimit(1)
            Text(state.artist).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct Bars: View {
    let state: PlaybackActivity.ContentState

    var body: some View {
        Image(systemName: state.isPlaying ? "waveform" : "pause.fill").accessibilityLabel(state.isPlaying ? "Playing" : "Paused")
    }
}

private struct SongProgress: View {
    let state: PlaybackActivity.ContentState

    var body: some View {
        Group {
            if state.isPlaying, let began = state.began, let ends = state.ends, began < ends {
                ProgressView(timerInterval: began...ends, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
            } else {
                ProgressView(value: min(max(state.progress, 0), 1))
            }
        }
        .tint(.primary)
        .labelsHidden()
    }
}

private struct Controls: View {
    let state: PlaybackActivity.ContentState

    var body: some View {
        HStack(spacing: 18) {
            Button(intent: PreviousSongIntent()) { Image(systemName: "backward.fill") }.accessibilityLabel("Previous")
            Button(intent: TogglePlaybackIntent()) { Image(systemName: state.isPlaying ? "pause.fill" : "play.fill").font(.title2).frame(width: 24) }
                .accessibilityLabel(state.isPlaying ? "Pause" : "Play")
            Button(intent: NextSongIntent()) { Image(systemName: "forward.fill") }.accessibilityLabel("Next")
        }
        .buttonStyle(.plain)
    }
}
