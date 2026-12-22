import InnertubeKit
import SwiftUI

struct SidePanel: View {
    @Environment(AppModel.self) private var app
    @Environment(\.isSite) private var isSite

    var body: some View {
        VStack(spacing: 0) {
            let selection = Binding(get: { app.panel ?? .queue }, set: { app.panel = $0 })
            let options: [(AppModel.Panel, String)] = [(.queue, "Up Next"), (.lyrics, "Lyrics"), (.related, "Related"), (.comments, "Comments")]
            if isSite {
                SiteTabs(selection: selection, options: options)
            } else {
                GlassTabs(label: "Panel", selection: selection, options: options.map { ($0.0, $0.1) })
                    .padding(.horizontal, 10)
                    .padding(.vertical, 12)
            }
            switch app.panel ?? .queue {
            case .queue: QueueView()
            case .lyrics: LyricsView(style: .panel)
            case .related: RelatedView()
            case .comments: CommentsView()
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct QueueView: View {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        @Bindable var player = player
        if player.queue.entries.isEmpty {
            ContentUnavailableView("Nothing queued", systemImage: "list.bullet", description: Text("Play something, and what comes next shows up here."))
        } else {
            HStack(spacing: 8) {
                Button { app.newPlaylist(adding: player.queue.entries.map(\.track)) } label: {
                    Label("Save Queue", systemImage: "plus").frame(maxWidth: .infinity)
                }
                .help("Save the queue as a playlist")
                Button { player.clearUpcoming() } label: {
                    Label("Clear", systemImage: "xmark").frame(maxWidth: .infinity)
                }
                .disabled(player.queue.upcoming.isEmpty)
                .help("Remove everything after the current song")
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 12)
            if player.tunings.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(player.tunings, id: \.self) { tuning in
                            let isOn = player.tuning == tuning
                            Button { player.tune(to: tuning) } label: {
                                Text(tuning.title)
                                    .font(.callout.weight(isOn ? .semibold : .regular))
                                    .foregroundStyle(isOn ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                                    .padding(.horizontal, 11)
                                    .frame(height: 26)
                                    .background(isOn ? AnyShapeStyle(.white.opacity(0.95)) : AnyShapeStyle(.primary.opacity(0.08)), in: .capsule)
                                    .contentShape(.capsule)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isOn ? .isSelected : [])
                        }
                    }
                }
                .contentMargins(.horizontal, 12, for: .scrollContent)
                .scrollIndicators(.never)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
                .accessibilityLabel("Tune autoplay")
            }
            List {
                if let current = player.queue.current {
                    SwiftUI.Section("Playing") { QueueRow(entry: current) }
                }
                SwiftUI.Section("Next") {
                    ForEach(player.queue.upcoming) { entry in
                        QueueRow(entry: entry)
                            .onTapGesture(count: 2) { player.jump(to: entry.id) }
                            .contextMenu {
                                Button("Play Now") { player.jump(to: entry.id) }
                                Button("Remove from Queue") { player.remove(entry.id) }
                                Divider()
                                TrackMenu(track: entry.track)
                            }
                    }
                    .onMove { player.moveUpcoming(from: $0, to: $1) }
                    .onDelete { offsets in
                        let upcoming = Array(player.queue.upcoming)
                        offsets.forEach { player.remove(upcoming[$0].id) }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            Toggle("Autoplay similar music", isOn: $player.autoplay)
                .toggleStyle(GlassSwitchStyle())
                .padding(12)
        }
    }
}

private struct QueueRow: View {
    let entry: PlayQueue.Entry

    var body: some View {
        HStack(spacing: 10) {
            ArtworkView(artwork: entry.track.artwork, width: 34, cornerRadius: 5)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.track.title).lineLimit(1)
                Text(entry.track.artistLine).font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }
}
