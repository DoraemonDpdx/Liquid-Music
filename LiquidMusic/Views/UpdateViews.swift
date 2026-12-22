import SwiftUI

/// Every step of an update, on a dark card over the main window.
struct UpdateScreen: View {
    private let updater = Updater.shared

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { content }
                    .padding(36)
                    .frame(width: 440, alignment: .leading)
                    .background(Color(white: 0.115), in: .rect(cornerRadius: 28))
                    .overlay { RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.1)) }
                    .shadow(color: .black.opacity(0.5), radius: 36, y: 16)
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(.black.opacity(0.72))
        .environment(\.colorScheme, .dark)
        .animation(.easeInOut(duration: 0.3), value: stage)
        .accessibilityAddTraits(.isModal)
        .onExitCommand { if stage != 4 { updater.later() } }
    }

    @ViewBuilder private var content: some View {
        switch updater.state {
        case .upToDate:
            tile("checkmark.seal.fill")
            heading("You’re up to date", "Liquid Music \(Updater.current) is the newest version.")
            if let date = updater.checkedAt {
                Label("Checked \(date.formatted(date: .omitted, time: .shortened))", systemImage: "clock").foregroundStyle(.secondary)
            }
            footer("Close") { pill("Check for Updates") { Task { await updater.check() } } }
        case .checking:
            tile("arrow.triangle.2.circlepath")
            heading("Checking for updates", "Asking GitHub whether a newer version is out.")
            UpdateProgressBar(fraction: nil)
            footer("Close") {}
        case .ready(let release):
            tile("sparkles")
            heading("Update Liquid Music", "Version \(release.version) is out. You have \(Updater.current).")
            notes(release.notes ?? "")
            Link("Read more on GitHub", destination: release.page).padding(.top, 16)
            footer("Later") { pill(updater.installsItself ? "Install and Relaunch" : "Download") { updater.install() } }
        case .downloading(let release, let fraction):
            tile("arrow.down.circle.fill")
            heading("Downloading update", "Liquid Music \(release.version) is on its way.")
            UpdateProgressBar(fraction: fraction)
            HStack {
                if let size = release.asset(updater.installsItself ? ".zip" : ".dmg")?.size {
                    Text("\(megabytes(Double(size) * fraction)) of \(megabytes(Double(size)))")
                }
                Spacer()
                Text(fraction, format: .percent.precision(.fractionLength(0))).fontWeight(.semibold)
            }
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .padding(.top, 10)
            footer("Keep Listening") {}
        case .installing(let release):
            tile("shippingbox.fill")
            heading("Installing \(release.version)", "Liquid Music will close and open again by itself.")
            UpdateProgressBar(fraction: nil)
        case .opened(let release):
            tile("macwindow.badge.plus")
            heading("Almost done", "The installer for \(release.version) is open. Quit Liquid Music, then drag the new one to Applications.")
            footer("Close") { pill("Quit") { NSApp.terminate(nil) } }
        case .failed(let reason):
            tile("exclamationmark.triangle.fill")
            heading("The update didn’t finish", reason)
            footer("Close") { pill("Try Again") { Task { await updater.check() } } }
        }
    }

    /// Progress alone doesn't animate the card.
    private var stage: Int {
        switch updater.state {
        case .upToDate: 0
        case .checking: 1
        case .ready: 2
        case .downloading: 3
        case .installing: 4
        case .opened: 5
        case .failed: 6
        }
    }

    private func tile(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 38, weight: .semibold))
            .foregroundStyle(LogoColors.gradient)
            .frame(width: 84, height: 84)
            .background(LinearGradient(colors: [Color(white: 0.17), Color(white: 0.05)], startPoint: .top, endPoint: .bottom), in: .rect(cornerRadius: 19))
            .overlay { RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.12)) }
            .padding(.bottom, 28)
            .accessibilityHidden(true)
    }

    private func heading(_ title: String, _ message: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 28, weight: .bold)).tracking(-0.4).accessibilityAddTraits(.isHeader)
            Text(message).font(.system(size: 16)).foregroundStyle(.secondary).lineSpacing(3)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.bottom, 24)
    }

    /// The first lines of the release's notes, one row each.
    private func notes(_ text: String) -> some View {
        let lines = text.split(whereSeparator: \.isNewline)
            .filter { $0.hasPrefix("- ") || $0.hasPrefix("* ") }
            .map { $0.dropFirst(2).replacing("**", with: "") }
            .prefix(6)
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(lines, id: \.self) { line in
                Label { Text(line).fixedSize(horizontal: false, vertical: true) } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(LogoColors.gradient)
                }
            }
        }
    }

    private func footer(_ close: String, @ViewBuilder action: () -> some View) -> some View {
        HStack {
            Button(close) { updater.later() }.buttonStyle(.plain).foregroundStyle(.secondary).keyboardShortcut(.cancelAction)
            Spacer()
            action()
        }
        .padding(.top, 30)
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonStyle(SitePillStyle(isProminent: true)).keyboardShortcut(.defaultAction)
    }

    private func megabytes(_ bytes: Double) -> String { Int64(bytes).formatted(.byteCount(style: .file)) }
}

/// Fills as the download comes in, with light running along it. Without a fraction it sweeps.
struct UpdateProgressBar: View {
    let fraction: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { space in
            TimelineView(.animation(paused: reduceMotion)) { time in
                let turn = reduceMotion ? 0.5 : time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.6) / 1.6
                let width = fraction.map { max(12, space.size.width * $0) } ?? space.size.width * 0.38
                Capsule()
                    .fill(LogoColors.gradient)
                    .overlay {
                        LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 70)
                            .offset(x: (width + 140) * turn - width / 2 - 70)
                            .opacity(reduceMotion ? 0 : 1)
                    }
                    .frame(width: width)
                    .clipShape(.capsule)
                    .offset(x: fraction == nil ? (space.size.width + width) * turn - width : 0)
                    .animation(.smooth(duration: 0.25), value: fraction)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .frame(height: 8)
        .background(.white.opacity(0.12), in: .capsule)
        .clipShape(.capsule)
        .accessibilityElement()
        .accessibilityLabel("Update progress")
        .accessibilityValue(fraction.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "Working")
    }
}

/// In the sidebar, only while there is something to install.
struct UpdateButton: View {
    private let updater = Updater.shared

    var body: some View {
        if let release = updater.available {
            Button { updater.open() } label: {
                HStack {
                    if updater.isBusy { ProgressView().controlSize(.small) } else { Image(systemName: "arrow.down.app") }
                    Text(updater.isBusy ? "Updating…" : "Update to \(release.version)").lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }
}

// MARK: - What's New

/// The notes for one version, shown once after it is installed.
struct ReleaseNote {
    struct Feature: Identifiable {
        let symbol: String
        let title: String
        let text: String
        var id: String { title }
    }

    /// Changes with every version that has something to say.
    let id: String
    let intro: String
    let features: [Feature]

    static let seenKey = "seenReleaseNote"
    static let latest = ReleaseNote(
        id: "0.1.0",
        intro: "The first release: YouTube Music as a native Mac app.",
        features: [
            Feature(symbol: "music.note.house", title: "Your Music, in Liquid Glass", text: "Home, Explore, your library, playlists, search, and synced lyrics."),
            Feature(symbol: "menubar.rectangle", title: "In the Menu Bar", text: "Control the music with the window closed. On macOS 27.3 there’s a Live Activity too."),
            Feature(symbol: "person.2", title: "Playlists Together", text: "Invite people to a playlist, or join one with a link."),
            Feature(symbol: "link", title: "Links Open Here", text: "Turn it on in Settings, and YouTube Music links from other apps open in Liquid Music."),
            Feature(symbol: "arrow.down.app", title: "Updates from GitHub", text: "New versions show up by themselves."),
        ]
    )
}

struct WhatsNewView: View {
    let note: ReleaseNote
    let done: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 88, height: 88)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 18)
                        .accessibilityHidden(true)
                    Text("What’s New in Liquid Music").font(.title2.bold()).padding(.bottom, 6)
                    Text(note.intro).font(.title3).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.bottom, 24)
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(note.features) { feature in
                            HStack(alignment: .top, spacing: 16) {
                                Image(systemName: feature.symbol).font(.system(size: 22)).foregroundStyle(LogoColors.gradient).frame(width: 32).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(feature.title).fontWeight(.semibold)
                                    Text(feature.text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .padding(.horizontal, 52)
                .padding(.top, 30)
                .padding(.bottom, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
            Button(action: done) { Text("Continue").frame(width: 200) }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .padding(.vertical, 20)
        }
        .frame(width: 460, height: 600)
    }
}
