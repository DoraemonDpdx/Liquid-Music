import InnertubeKit
import SwiftUI

/// What the current track's page says about it: loaded once per track, for the panel that is open.
private struct TrackPage<Value, Content: View>: View {
    let empty: String
    let symbol: String
    let load: (InnertubeClient, String) async throws -> Value?
    @ViewBuilder let content: (Value) -> Content

    private enum Phase { case loading, loaded(Value), missing, failed(any Error) }
    private struct Request: Equatable { let videoID: String?; let attempt: Int }

    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @State private var phase = Phase.loading
    @State private var attempt = 0

    var body: some View {
        Group {
            switch phase {
            case _ where player.current == nil:
                ContentUnavailableView("Nothing playing", systemImage: symbol, description: Text("Play something first."))
            case .loading: ProgressView()
            case .loaded(let value): content(value)
            case .missing: ContentUnavailableView(empty, systemImage: symbol)
            case .failed(let error): LoadFailedView(error: error) { attempt += 1 }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: Request(videoID: player.current?.videoID, attempt: attempt)) {
            guard let id = player.current?.videoID else { return }
            phase = .loading
            do {
                phase = try await load(app.client, id).map(Phase.loaded) ?? .missing
            } catch where !error.isCancellation {
                phase = .failed(error)
            } catch {}
        }
    }
}

/// Songs, playlists, and artists like the current one.
struct RelatedView: View {
    var body: some View {
        TrackPage(empty: "Nothing related", symbol: "sparkles") { client, id -> BrowsePage? in
            guard let related = try await client.queue(videoID: id).relatedID else { return nil }
            let page = try await client.page(BrowseEndpoint(id: related))
            return page.shelves.isEmpty ? nil : page
        } content: { page in
            RelatedPage(page: page)
        }
    }
}

private struct RelatedPage: View {
    @State var page: BrowsePage

    var body: some View { PageView(page: $page, isNarrow: true) }
}

struct CommentsView: View {
    var body: some View {
        TrackPage(empty: "No comments", symbol: "text.bubble") { client, id -> CommentPage? in
            guard let token = try await client.queue(videoID: id).commentsToken else { return nil }
            let page = try await client.comments(token)
            return page.comments.isEmpty ? nil : page
        } content: { page in
            CommentList(first: page)
        }
    }
}

private struct CommentList: View {
    let first: CommentPage
    @Environment(AppModel.self) private var app
    @State private var comments: [Comment]
    @State private var continuation: String?
    @State private var order: CommentPage.Order?

    init(first: CommentPage) {
        self.first = first
        _comments = State(initialValue: first.comments)
        _continuation = State(initialValue: first.continuation)
        _order = State(initialValue: first.orders.first(where: \.isSelected) ?? first.orders.first)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                HStack {
                    if let count = first.count { Text("\(count) comments").font(.headline) }
                    Spacer()
                    if let order, first.orders.count > 1 {
                        GlassPicker(label: "Sort by", selection: Binding(get: { order }, set: choose), options: first.orders.map { ($0, $0.title) })
                    }
                }
                ForEach(comments) { CommentRow(comment: $0) }
                if let token = continuation {
                    ProgressView().controlSize(.small).frame(maxWidth: .infinity).task(id: token) { await load(token, replacing: false) }
                }
            }
            .padding(16)
        }
        .id(order)
    }

    private func choose(_ new: CommentPage.Order) {
        order = new
        comments = []
        continuation = nil
        Task { await load(new.token, replacing: true) }
    }

    private func load(_ token: String, replacing: Bool) async {
        let chosen = order
        let page = try? await app.client.comments(token)
        guard !Task.isCancelled, chosen == order else { return }
        // The service can repeat a comment on the next page.
        let known = Set(replacing ? [] : comments.map(\.id))
        comments = (replacing ? [] : comments) + (page?.comments ?? []).filter { !known.contains($0.id) }
        continuation = page?.continuation
    }
}

private struct CommentRow: View {
    let comment: Comment
    var isReply = false
    @Environment(AppModel.self) private var app
    @State private var isExpanded = false
    @State private var replies: [Comment]?
    @State private var showsReplies = false
    @State private var moreReplies: String?

    /// About eight lines in the panel.
    private var isLong: Bool { comment.text.count > 320 || comment.text.count(where: \.isNewline) > 7 }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ArtworkView(
                artwork: comment.avatar.map { Artwork(url: $0, aspectRatio: 1) },
                width: isReply ? 22 : 30, height: isReply ? 22 : 30, cornerRadius: 0, isRound: true
            )
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(comment.author).fontWeight(.medium).lineLimit(1)
                    if comment.isByArtist { Image(systemName: "music.microphone").accessibilityLabel("Artist") }
                    Text(comment.date).foregroundStyle(.secondary).lineLimit(1).layoutPriority(-1)
                }
                .font(.callout)
                Text(comment.text)
                    .lineLimit(isExpanded || !isLong ? nil : 8)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                if isLong { Button(isExpanded ? "Show Less" : "Read More") { isExpanded.toggle() }.buttonStyle(.link) }
                HStack(spacing: 14) {
                    if let likes = comment.likeCount { Label(likes, systemImage: "hand.thumbsup").accessibilityLabel("\(likes) likes") }
                    if let token = comment.repliesToken, let count = comment.replyCount {
                        Button { toggleReplies(token) } label: {
                            Label(count == "1" ? "1 reply" : "\(count) replies", systemImage: showsReplies ? "chevron.up" : "chevron.down")
                        }
                        .buttonStyle(.plain)
                    }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                if showsReplies {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(replies ?? []) { CommentRow(comment: $0, isReply: true) }
                        if replies == nil {
                            ProgressView().controlSize(.small)
                        } else if let moreReplies {
                            Button("More Replies") { Task { await loadReplies(moreReplies) } }.buttonStyle(.link)
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func toggleReplies(_ token: String) {
        showsReplies.toggle()
        if showsReplies, replies == nil { Task { await loadReplies(token) } }
    }

    private func loadReplies(_ token: String) async {
        let page = try? await app.client.comments(token)
        let known = Set((replies ?? []).map(\.id))
        replies = (replies ?? []) + (page?.comments ?? []).filter { !known.contains($0.id) }
        moreReplies = page?.continuation
    }
}
