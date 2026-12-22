import InnertubeKit
import SwiftUI

/// The Better Lyrics theme marketplace.
struct ThemesView: View {
    private enum Order: String, CaseIterable { case popular = "Most Installed", rated = "Highest Rated", name = "Name" }
    private enum Scope: String, CaseIterable { case all = "Marketplace", installed = "Installed" }

    @Environment(AppModel.self) private var app
    @State private var order = Order.popular
    @State private var scope = Scope.all
    @State private var selected: LyricsTheme?
    @State private var error: (any Error)?
    @State private var attempt = 0

    private var themes: [LyricsTheme] {
        let library = app.themes
        let all = scope == .all ? library.catalog : library.installed.map(\.theme)
        return switch order {
        case .name: all
        case .popular: all.sorted { (library.stats[$0.id]?.installs ?? 0) > (library.stats[$1.id]?.installs ?? 0) }
        case .rated: all.sorted { (library.stats[$0.id]?.rating ?? 0) > (library.stats[$1.id]?.rating ?? 0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                intro
                HStack {
                    GlassTabs(label: "Show", selection: $scope, options: Scope.allCases.map { ($0, $0.rawValue) }, isGlass: true).fixedSize()
                    Spacer()
                    GlassPicker(label: "Sort by", selection: $order, options: Order.allCases.map { ($0, $0.rawValue) })
                }
                if scope == .all, themes.isEmpty {
                    Group {
                        if let error { LoadFailedView(error: error) { attempt += 1 } } else { ProgressView() }
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                } else if themes.isEmpty {
                    ContentUnavailableView("No themes installed", systemImage: "paintpalette", description: Text("Pick one from the marketplace."))
                        .frame(maxWidth: .infinity, minHeight: 240)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 20, alignment: .top)], spacing: 26) {
                    ForEach(themes) { theme in ThemeCard(theme: theme) { selected = theme } }
                }
            }
            .padding(24)
        }
        .navigationTitle("Lyrics Themes")
        .sheet(item: $selected) { ThemeDetail(theme: $0) }
        .task(id: attempt) {
            error = nil
            do { try await app.themes.loadCatalog() } catch where !error.isCancellation { self.error = error } catch {}
        }
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Themes by the Better Lyrics community").font(.title2.bold())
                Text("They restyle the lyrics here. Parts written for the YouTube Music website, such as its layout and animated backgrounds, have no effect in this app.")
                    .foregroundStyle(.secondary)
                Link("About the marketplace", destination: URL(string: "https://github.com/better-lyrics/themes")!)
            }
            Spacer(minLength: 0)
            if app.themes.active != nil {
                Button("Use Default Look") { app.themes.use(nil) }.buttonStyle(.glass).tint(nil).controlSize(.large)
            }
        }
    }
}

private struct ThemeCard: View {
    let theme: LyricsTheme
    let open: () -> Void
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 8) {
                    ThemeImage(url: theme.imageURLs.first, width: 400)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(theme.title).font(.headline).lineLimit(1)
                        Text(theme.creators.joined(separator: ", ")).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows details")
            HStack {
                ThemeStatsLabel(theme: theme)
                Spacer()
                ThemeButton(theme: theme)
            }
        }
        .frosted(padding: 12)
    }
}

private struct ThemeImage: View {
    let url: URL?
    let width: CGFloat

    var body: some View {
        // Drawn at the size of its space, whatever the picture's shape.
        Color.clear
            .aspectRatio(16 / 10, contentMode: .fit)
            .overlay {
                GeometryReader { geometry in
                    ArtworkView(
                        artwork: url.map { Artwork(url: $0, aspectRatio: 1.6) },
                        width: geometry.size.width, height: geometry.size.height, cornerRadius: 10
                    )
                }
            }
            .accessibilityHidden(true)
    }
}

private struct ThemeStatsLabel: View {
    let theme: LyricsTheme
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack(spacing: 10) {
            if let stats = app.themes.stats[theme.id] {
                if let rating = stats.rating {
                    Label(rating.formatted(.number.precision(.fractionLength(1))), systemImage: "star.fill")
                        .accessibilityLabel("Rated \(rating.formatted(.number.precision(.fractionLength(1)))) out of 5")
                }
                Label(stats.installs.formatted(.number.notation(.compactName)), systemImage: "arrow.down.circle")
                    .accessibilityLabel("\(stats.installs) installs")
            }
        }
        .labelStyle(.titleAndIcon)
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}

/// Install, use, or update.
private struct ThemeButton: View {
    let theme: LyricsTheme
    @Environment(AppModel.self) private var app

    var body: some View {
        let library = app.themes
        Group {
            if library.installing.contains(theme.id) {
                ProgressView().controlSize(.small)
            } else if !library.isInstalled(theme) {
                Button("Install") { install() }
            } else if library.hasUpdate(theme) {
                Button("Update") { install() }
            } else if library.activeID == theme.id {
                Label("In Use", systemImage: "checkmark").foregroundStyle(.tint)
            } else {
                Button("Use") { library.use(theme.id) }
            }
        }
        .buttonStyle(.glass)
        .tint(nil)
        .buttonBorderShape(.capsule)
    }

    private func install() {
        // The copy here may be older than the one in the marketplace.
        let latest = app.themes.catalog.first { $0.id == theme.id } ?? theme
        Task {
            do { try await app.themes.install(latest) } catch { app.notice = error.localizedDescription }
        }
    }
}

private struct ThemeDetail: View {
    let theme: LyricsTheme
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(theme.imageURLs, id: \.self) { ThemeImage(url: $0, width: 460).frame(width: 460) }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .contentMargins(.horizontal, 20, for: .scrollContent)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(theme.title).font(.title.bold())
                        HStack(spacing: 4) {
                            Text("By")
                            ForEach(theme.creators, id: \.self) { name in
                                // A GitHub user name, except for the few who gave another one.
                                if name.wholeMatch(of: /[A-Za-z0-9-]+/) != nil, let url = URL(string: "https://github.com/\(name)") {
                                    Link(name, destination: url)
                                } else {
                                    Text(name)
                                }
                            }
                        }
                        ThemeStatsLabel(theme: theme)
                        Text((try? AttributedString(markdown: theme.details, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(theme.details))
                            .textSelection(.enabled)
                        if theme.hasShaders {
                            Label("Its animated background isn’t shown in this app.", systemImage: "info.circle").foregroundStyle(.secondary)
                        }
                        if !theme.version.isEmpty { Text("Version \(theme.version)").font(.callout).foregroundStyle(.secondary) }
                        if !theme.repository.isEmpty { Link("View on GitHub", destination: theme.repositoryURL) }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 20)
            }
            Divider()
            HStack {
                if app.themes.isInstalled(theme) {
                    Button("Remove", role: .destructive) { app.themes.remove(theme) }
                }
                Spacer()
                ThemeButton(theme: theme)
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 560, height: 600)
    }
}
