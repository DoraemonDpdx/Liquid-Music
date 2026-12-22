import InnertubeKit
import SwiftUI

/// The toolbar's search field, with suggested searches and matching music while typing.
struct SearchField: ViewModifier {
    @Environment(AppModel.self) private var app
    @Environment(Player.self) private var player
    @FocusState private var isFocused: Bool
    @State private var suggestions = SearchSuggestions()

    func body(content: Content) -> some View {
        @Bindable var app = app
        content
            .searchable(text: $app.searchText, placement: .toolbar, prompt: "Songs, albums, artists")
            .searchFocused($isFocused)
            .searchSuggestions {
                SwiftUI.Section {
                    ForEach(suggestions.queries, id: \.self) { query in
                        Button { submit(query) } label: { Label(query, systemImage: "magnifyingglass") }
                    }
                }
                SwiftUI.Section {
                    ForEach(suggestions.items, id: \.self) { item in
                        Button { choose(item) } label: { SuggestedItem(item: item) }
                    }
                }
            }
            .onSubmit(of: .search) { submit(nil) }
            .onChange(of: app.isSearchFocused) { _, focused in isFocused = focused }
            .onChange(of: isFocused) { _, focused in app.isSearchFocused = focused }
            .task(id: app.searchText) {
                guard isFocused, !app.searchText.isEmpty, app.searchText != app.submittedQuery else {
                    suggestions = SearchSuggestions()
                    return
                }
                // Wait for a pause in typing.
                guard (try? await Task.sleep(for: .milliseconds(180))) != nil,
                      let result = try? await app.client.suggestions(for: app.searchText), !Task.isCancelled,
                      app.searchText != app.submittedQuery else { return }
                suggestions = result
            }
    }

    private func submit(_ query: String?) {
        suggestions = SearchSuggestions()
        app.submitSearch(query)
    }

    private func choose(_ item: ShelfItem) {
        suggestions = SearchSuggestions()
        app.isSearchFocused = false
        switch item {
        case .track(let track): player.playRadio(from: track)
        case .card(let card): app.open(card.endpoint)
        }
    }
}

struct SuggestedItem: View {
    let item: ShelfItem

    var body: some View {
        switch item {
        case .track(let track): row(track.title, track.listSubtitle, track.artwork, isRound: false)
        case .card(let card): row(card.title, card.subtitle, card.artwork, isRound: card.endpoint.kind == .artist)
        }
    }

    private func row(_ title: String, _ subtitle: String?, _ artwork: Artwork?, isRound: Bool) -> some View {
        HStack(spacing: 10) {
            ArtworkView(artwork: artwork, width: 34, height: 34, cornerRadius: 5, isRound: isRound)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).lineLimit(1)
                if let subtitle { Text(subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(1) }
            }
        }
        .padding(.vertical, 2)
    }
}

struct SearchResultsView: View {
    @Environment(AppModel.self) private var app
    @State private var page: BrowsePage?
    @State private var error: (any Error)?
    @State private var attempt = 0
    /// From the last unfiltered answer, so the row of kinds stays put while one is chosen.
    @State private var filters: [SearchOption] = []
    @State private var places: [SearchOption] = []

    private struct Request: Equatable { let query: String; let params: String?; let attempt: Int }

    var body: some View {
        Group {
            if let shown = page {
                PageView(page: Binding(get: { page ?? shown }, set: { page = $0 }), inSearch: true)
            } else if let error {
                LoadFailedView(error: error) { attempt += 1 }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaBar(edge: .top) {
            VStack(spacing: 10) {
                if places.count > 1 {
                    GlassTabs(label: "Search in", selection: Binding(
                        get: { app.searchPlace ?? places.first { $0.isSelected } ?? places[0] },
                        set: { app.searchFilter = nil; app.searchPlace = $0 }
                    ), options: places.map { ($0, $0.title) }, isGlass: true)
                    .fixedSize()
                }
                if !filters.isEmpty { filterRow }
            }
            .padding(.vertical, 10)
        }
        .navigationTitle("“\(app.submittedQuery)”")
        .task(id: Request(query: app.submittedQuery, params: (app.searchFilter ?? app.searchPlace)?.params, attempt: attempt)) {
            page = nil
            error = nil
            do {
                let results = try await app.client.search(app.submittedQuery, params: (app.searchFilter ?? app.searchPlace)?.params)
                page = results.page
                if app.searchFilter == nil { filters = results.filters }
                if places.isEmpty || app.searchPlace == nil && app.searchFilter == nil { places = results.places }
            } catch where !error.isCancellation {
                self.error = error
            } catch {}
        }
    }

    private var filterRow: some View {
        GlassChips(
            label: "Kinds of results", options: [("", "All")] + filters.map { ($0.title, $0.title) }, selection: app.searchFilter?.title ?? ""
        ) { title in
            app.searchFilter = app.searchFilter?.title == title ? nil : filters.first { $0.title == title }
        }
        .contentMargins(.horizontal, 24, for: .scrollContent)
    }
}
