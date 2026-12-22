import InnertubeKit
import SwiftUI

struct ShelfView: View {
    @Binding var shelf: Shelf
    var isAlbum = false
    var inSearch = false
    var isNarrow = false
    /// Set when the rows belong to a playlist the user can change.
    var editablePlaylistID: String?
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @State private var scroll = ScrollPosition(edge: .leading)
    @State private var reach = Reach()

    /// How far a carousel has scrolled, and how far it can.
    private struct Reach: Equatable {
        var offset: CGFloat = 0
        var end: CGFloat = 0
        var page: CGFloat = 0
    }

    @Environment(\.isSite) private var isSite
    private var margin: CGFloat { isNarrow ? 16 : 24 }
    private var tileWidth: CGFloat { isNarrow ? 128 : isSite ? 180 : 168 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title = shelf.title { heading(title) }
            switch shelf.layout {
            case .carousel: carousel
            case .grid: grid
            case .list: list
            case .topResult: list
            }
        }
    }

    private func heading(_ title: String) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            headingText(title).frame(maxWidth: .infinity, alignment: .leading)
            GlassEffectContainer(spacing: 2) {
                HStack(spacing: 8) {
                    if isSongCarousel {
                        Button("Play All") { player.play(shelf.tracks) }.buttonBorderShape(.capsule)
                    }
                    if isSite, let more = shelf.more { Button("More") { app.open(more) } }
                    if shelf.layout == .carousel, !isNarrow, reach.end > 1 {
                        arrow("Previous", "chevron.left", isEnabled: reach.offset > 1) { reach.offset - reach.page }
                        arrow("Next", "chevron.right", isEnabled: reach.offset < reach.end - 1) { reach.offset + reach.page }
                    }
                }
                .modifier(ShelfButtons())
            }
        }
        .padding(.horizontal, margin)
    }

    private func arrow(_ title: String, _ symbol: String, isEnabled: Bool, target: @escaping () -> CGFloat) -> some View {
        Button {
            withAnimation(.smooth(duration: 0.45)) { scroll.scrollTo(x: min(max(target(), 0), reach.end)) }
        } label: {
            Image(systemName: symbol).fontWeight(.semibold).frame(width: 12, height: 16)
        }
        .buttonBorderShape(.circle)
        .disabled(!isEnabled)
        .help(title)
        .accessibilityLabel(title)
    }

    private func headingText(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let strapline = shelf.strapline {
                Text(isSite ? strapline.uppercased() : strapline).font(.subheadline).foregroundStyle(.secondary)
            }
            if isSite {
                Text(title).font(.system(size: isNarrow ? 20 : 28, weight: .bold))
            } else if let more = shelf.more {
                Button { app.open(more) } label: {
                    HStack(spacing: 4) {
                        Text(title).font(.title2.bold())
                        Image(systemName: "chevron.right").font(.callout.bold()).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Shows all")
            } else {
                Text(title).font(.title2.bold())
            }
        }
        .accessibilityAddTraits(.isHeader)
    }

    /// Songs in a carousel read better as columns of rows. Videos stay as tiles.
    private var isSongCarousel: Bool {
        let tracks = shelf.tracks
        return tracks.count == shelf.items.count && tracks.count >= 4
            && !tracks.allSatisfy { ($0.artwork?.aspectRatio ?? 1) > 1.3 }
    }

    @ViewBuilder private var carousel: some View {
        ScrollView(.horizontal) {
            if isSongCarousel {
                LazyHGrid(rows: Array(repeating: GridItem(.fixed(52), spacing: 4), count: min(4, shelf.items.count)), spacing: 16) {
                    ForEach(Array(shelf.tracks.enumerated()), id: \.offset) { index, track in
                        TrackRow(track: track, style: .compact) { player.play(shelf.tracks, startingAt: index) }
                            .frame(width: isNarrow ? 280 : 320)
                    }
                }
                .scrollTargetLayout()
            } else {
                LazyHStack(alignment: .top, spacing: 18) { tiles(width: tileWidth) }
                    .scrollTargetLayout()
            }
        }
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .scrollIndicators(.never)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition($scroll)
        .onScrollGeometryChange(for: Reach.self) { geometry in
            let insets = geometry.contentInsets.leading + geometry.contentInsets.trailing
            return Reach(
                offset: geometry.contentOffset.x + geometry.contentInsets.leading,
                end: geometry.contentSize.width + insets - geometry.containerSize.width,
                page: (geometry.containerSize.width - insets) * 0.85
            )
        } action: { reach = $1 }
    }

    @ViewBuilder private var grid: some View {
        let isMoods = shelf.cards.allSatisfy { $0.artwork == nil }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: isMoods ? 170 : 160), spacing: 18, alignment: .top)], alignment: .leading, spacing: isMoods ? 10 : 22) {
            tiles(width: 160)
        }
        .padding(.horizontal, 24)
        more
    }

    private func tiles(width: CGFloat) -> some View {
        ForEach(Array(shelf.items.enumerated()), id: \.offset) { _, item in
            switch item {
            case .card(let card) where card.artwork == nil: MoodButton(card: card)
            case .card(let card): CardTile(card: card, width: width)
            case .track(let track): TrackTile(track: track, height: height(of: track, width: width))
            }
        }
    }

    /// Everything in a row is as tall as the album covers in it. Rows of nothing but videos are lower.
    private func height(of track: Track, width: CGFloat) -> CGFloat {
        if shelf.layout == .grid { return track.hasVideo ? width / 16 * 9 : width }
        return shelf.cards.isEmpty && shelf.tracks.allSatisfy(\.hasVideo) ? min(width, 128) : width
    }

    private var list: some View {
        LazyVStack(spacing: 0) {
            let tracks = shelf.tracks
            ForEach(Array(shelf.items.enumerated()), id: \.offset) { index, item in
                switch item {
                case _ where shelf.layout == .topResult && index == 0:
                    TopResultCard(item: item)
                case .card(let card):
                    CardRow(card: card)
                case .track(let track):
                    TrackRow(track: track, style: isAlbum ? .album(number: index + 1) : inSearch ? .result : .full, edits: edits(for: track, at: index)) {
                        // Search results are alternatives, not a playlist, so follow with the song's radio.
                        if inSearch {
                            player.playRadio(from: track)
                        } else {
                            player.play(tracks, startingAt: tracks.firstIndex(of: track))
                        }
                    }
                    .modifier(Reorderable(itemID: editablePlaylistID == nil ? nil : track.playlistItemID, title: track.title) { move($0, to: index) })
                }
            }
            more
        }
        .padding(.horizontal, 16)
    }

    private func edits(for track: Track, at index: Int) -> TrackRow.Edits? {
        guard let id = editablePlaylistID, let itemID = track.playlistItemID else { return nil }
        return TrackRow.Edits(
            remove: {
                shelf.items.removeAll { $0.playlistItemID == itemID }
                app.playlists.remove(track, from: id)
            },
            moveUp: index > 0 ? { move(itemID, to: index - 1) } : nil,
            moveDown: index < shelf.items.count - 1 ? { move(itemID, to: index + 1) } : nil
        )
    }

    /// Puts an entry where another one is now.
    private func move(_ itemID: String, to index: Int) {
        guard let id = editablePlaylistID, let source = shelf.items.firstIndex(where: { $0.playlistItemID == itemID }),
              source != index, case .track(let track) = shelf.items[source] else { return }
        // Past the last loaded row the next entry is unknown, so stop just before it.
        let last = shelf.items.count - (shelf.continuation == nil ? 1 : 2)
        let target = min(index, last)
        guard target != source, target >= 0 else { return }
        var items = shelf.items
        items.insert(items.remove(at: source), at: target)
        shelf.items = items
        let successor: Track? = if items.indices.contains(target + 1), case .track(let next) = items[target + 1] { next } else { nil }
        app.playlists.move(track, before: successor, in: id)
    }

    @ViewBuilder private var more: some View {
        if let token = shelf.continuation {
            ProgressView()
                .controlSize(.small)
                .frame(maxWidth: .infinity)
                .padding()
                .task(id: token) { await loadMore(token) }
        }
    }

    private func loadMore(_ token: String) async {
        do {
            let next = try await app.client.moreItems(token, inSearch: inSearch)
            guard shelf.continuation == token else { return }
            var updated = shelf
            updated.items += next.items
            updated.continuation = next.items.isEmpty ? nil : next.continuation
            shelf = updated
        } catch where !error.isCancellation {
            shelf.continuation = nil
        } catch {}
    }
}

private extension ShelfItem {
    var playlistItemID: String? { if case .track(let track) = self { track.playlistItemID } else { nil } }
}

/// Lets rows of an editable playlist be dragged onto each other.
private struct Reorderable: ViewModifier {
    let itemID: String?
    let title: String
    let drop: (String) -> Void
    @State private var isTargeted = false

    func body(content: Content) -> some View {
        if let itemID {
            content
                .draggable(itemID) { Text(title).padding(8) }
                .dropDestination(for: String.self) { items, _ in
                    guard let dropped = items.first, dropped != itemID else { return false }
                    drop(dropped)
                    return true
                } isTargeted: { isTargeted = $0 }
                .background(.tint.opacity(isTargeted ? 0.2 : 0), in: .rect(cornerRadius: 8))
        } else {
            content
        }
    }
}

// MARK: - Tiles

struct CardTile: View {
    let card: Card
    let width: CGFloat
    @Environment(\.isSite) private var isSite
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @State private var isHovered = false

    private var isArtist: Bool { card.endpoint.kind == .artist }

    var body: some View {
        Button { app.open(card.endpoint) } label: {
            VStack(alignment: isArtist ? .center : .leading, spacing: 3) {
                ArtworkView(artwork: card.artwork, width: width, height: width, cornerRadius: isSite ? 4 : 8, isRound: isArtist)
                    .overlay(alignment: .bottomTrailing) { playButton }
                    .padding(.bottom, 5)
                Text(card.title).fontWeight(.medium).lineLimit(2)
                if let subtitle = card.subtitle {
                    Text(subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            .multilineTextAlignment(isArtist ? .center : .leading)
            .frame(width: width, alignment: isArtist ? .center : .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .contextMenu { CardMenu(card: card) }
    }

    @ViewBuilder private var playButton: some View {
        if let id = card.playlistID, isHovered {
            Button("Play \(card.title)", systemImage: "play.fill") { player.play(playlistID: id) }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .tint(nil)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding(8)
        }
    }
}

/// A music video.
struct TrackTile: View {
    let track: Track
    let height: CGFloat
    @Environment(Player.self) private var player
    @Environment(\.isSite) private var isSite

    private var width: CGFloat { height * min(max(track.artwork?.aspectRatio ?? 1, 1), 16 / 9) }

    var body: some View {
        Button { player.playRadio(from: track) } label: {
            VStack(alignment: .leading, spacing: 3) {
                ArtworkView(artwork: track.artwork, width: width, height: height, cornerRadius: isSite ? 4 : 8)
                    .padding(.bottom, 5)
                Text(track.title).fontWeight(.medium).lineLimit(2)
                Text(track.artistLine).font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
            .multilineTextAlignment(.leading)
            .frame(width: width, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu { TrackMenu(track: track) }
    }
}

private struct ShelfButtons: ViewModifier {
    @Environment(\.isSite) private var isSite

    func body(content: Content) -> some View {
        if isSite { content.buttonStyle(SitePillStyle()) } else { content.buttonStyle(.glass).tint(nil) }
    }
}

private struct MoodButton: View {
    let card: Card
    @Environment(\.isSite) private var isSite
    @Environment(AppModel.self) private var app

    var body: some View {
        Button { app.open(card.endpoint) } label: {
            Text(card.title)
                .fontWeight(.medium)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(isSite ? AnyShapeStyle(SiteColor.raised) : AnyShapeStyle(.ultraThinMaterial), in: .rect(cornerRadius: isSite ? 6 : 12))
                .overlay(alignment: .leading) { if isSite { SiteColor.stripe(for: card.title).frame(width: 6).clipShape(.rect(topLeadingRadius: 6, bottomLeadingRadius: 6)) } }
                .overlay { RoundedRectangle(cornerRadius: isSite ? 6 : 12).strokeBorder(.white.opacity(0.14)).allowsHitTesting(false) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// An album, artist, or playlist inside a list, such as mixed search results.
private struct CardRow: View {
    let card: Card
    @Environment(AppModel.self) private var app
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 12) {
            Button { app.open(card.endpoint) } label: {
                HStack(spacing: 12) {
                    ArtworkView(artwork: card.artwork, width: 40, cornerRadius: 5, isRound: card.endpoint.kind == .artist)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.title).lineLimit(1)
                        if let subtitle = card.subtitle {
                            Text(subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            Group {
                if isHovered { MoreButton { CardMenu(card: card) } } else { Color.clear.accessibilityHidden(true) }
            }
            .frame(width: 24, height: 24)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(isHovered ? 0.6 : 0), in: .rect(cornerRadius: 8))
        .onHover { isHovered = $0 }
        .contextMenu { CardMenu(card: card) }
    }
}

/// The best match of a search, large, with what to play from it.
private struct TopResultCard: View {
    let item: ShelfItem
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player

    var body: some View {
        switch item {
        case .card(let card):
            content(
                title: card.title, subtitle: card.subtitle, artwork: card.artwork, isRound: card.endpoint.kind == .artist,
                chevron: true, open: { app.open(card.endpoint) }
            ) {
                if let id = card.shuffleID {
                    primary("Shuffle", "shuffle") { player.play(playlistID: id) }
                } else if let id = card.playlistID {
                    primary("Play", "play.fill") { player.play(playlistID: id) }
                    secondary("Shuffle", "shuffle") { player.play(playlistID: id, shuffled: true) }
                }
                if let id = card.mixID {
                    secondary("Mix", "dot.radiowaves.left.and.right") { player.play(playlistID: id) }
                }
            }
            .contextMenu { CardMenu(card: card) }
        case .track(let track):
            content(
                title: track.title, subtitle: track.listSubtitle, artwork: track.artwork, isRound: false,
                chevron: false, open: { player.playRadio(from: track) }
            ) {
                primary("Play", "play.fill") { player.playRadio(from: track) }
                secondary("Save", "plus") { app.addToPlaylist(track) }
            }
            .contextMenu { TrackMenu(track: track) }
        }
    }

    private func content(
        title: String, subtitle: String?, artwork: Artwork?, isRound: Bool, chevron: Bool,
        open: @escaping () -> Void, @ViewBuilder actions: () -> some View
    ) -> some View {
        HStack(spacing: 20) {
            Button(action: open) {
                ArtworkView(artwork: artwork, width: 116, height: 116, cornerRadius: 10, isRound: isRound)
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Button(action: open) {
                    HStack(spacing: 6) {
                        Text(title).font(.title.bold()).lineLimit(2)
                        if chevron { Image(systemName: "chevron.right").font(.title3.bold()).foregroundStyle(.tertiary) }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                if let subtitle { Text(subtitle).foregroundStyle(.secondary).lineLimit(1) }
                HStack(spacing: 10) { actions() }
                    .controlSize(.large)
                    .buttonBorderShape(.capsule)
                    .padding(.top, 10)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .modifier(FrostedCard(padding: 0))
        .padding(.horizontal, 8)
        .padding(.bottom, 10)
    }

    private func primary(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: symbol).padding(.horizontal, 6) }.buttonStyle(.glassProminent)
    }

    private func secondary(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Label(title, systemImage: symbol).padding(.horizontal, 6) }.buttonStyle(.glass).tint(nil)
    }
}

extension Track {
    /// "Song • Daft Punk • 1.2B plays • Discovery"
    var listSubtitle: String {
        [kind, artists.isEmpty ? nil : artistLine, playCount, album?.text].compactMap(\.self).joined(separator: " • ")
    }
}

extension Shelf {
    /// A copy whose identity is unique within a longer page.
    func renumbered(_ index: Int) -> Shelf {
        Shelf(id: "\(index)-more", title: title, strapline: strapline, layout: layout, items: items, more: more, continuation: continuation)
    }
}
