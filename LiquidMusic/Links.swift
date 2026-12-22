import AppKit
import InnertubeKit
import SwiftUI

/// Links that other apps hand over. macOS gives web links only to the default browser, so the app can take
/// that place: it opens YouTube Music links itself and passes every other link on.
enum LinkRouter {
    private static let browserKey = "browserForOtherLinks"
    private static let sample = URL(string: "https://example.com")!

    /// Set once the window is ready. Links that arrive earlier wait.
    static var open: ((MusicLink) -> Void)? {
        didSet {
            guard let open else { return }
            waiting.forEach(open)
            waiting = []
        }
    }
    private static var waiting: [MusicLink] = []

    static var isDefault: Bool {
        NSWorkspace.shared.urlForApplication(toOpen: sample).flatMap(Bundle.init(url:))?.bundleIdentifier == Bundle.main.bundleIdentifier
    }

    /// The browser that gets every other link.
    static var browser: URL? {
        let stored = UserDefaults.standard.string(forKey: browserKey).flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }
        return stored ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari")
    }

    static var browserName: String { browser.map { FileManager.default.displayName(atPath: $0.path).replacing(".app", with: "") } ?? "your browser" }

    /// macOS asks the user to agree to this.
    static func setDefault(_ isOn: Bool) async throws {
        if isOn {
            let current = NSWorkspace.shared.urlForApplication(toOpen: sample).flatMap(Bundle.init(url:))?.bundleIdentifier
            if let current, current != Bundle.main.bundleIdentifier { UserDefaults.standard.set(current, forKey: browserKey) }
            try await NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: "http")
        } else if let browser {
            try await NSWorkspace.shared.setDefaultApplication(at: browser, toOpenURLsWithScheme: "http")
        }
    }

    static func receive(_ urls: [URL]) {
        let links = urls.map { url in (url, MusicLink(url)) }
        for case let (_, link?) in links { if let open { open(link) } else { waiting.append(link) } }
        // Named outright, or the default browser, this app, would get them again.
        let others = links.filter { $0.1 == nil && ["http", "https"].contains($0.0.scheme?.lowercased()) }.map(\.0)
        if !others.isEmpty, let browser { NSWorkspace.shared.open(others, withApplicationAt: browser, configuration: NSWorkspace.OpenConfiguration()) }
    }
}

struct LinkSettings: View {
    @State private var isOn = LinkRouter.isDefault
    @State private var isChanging = false
    @State private var problem: String?

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: change)) {
            Text("Open YouTube Music links in Liquid Music")
            Text(problem ?? "Makes this app your default browser. music.youtube.com links from other apps open here, and every other link goes on to \(LinkRouter.browserName). Links you click inside a browser stay there.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .disabled(isChanging)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in isOn = LinkRouter.isDefault }
    }

    private func change(_ new: Bool) {
        isChanging = true
        problem = nil
        Task {
            do {
                try await LinkRouter.setDefault(new)
            } catch {
                problem = "macOS didn’t make the change. You can choose the default browser in System Settings > Desktop & Dock."
            }
            isOn = LinkRouter.isDefault
            isChanging = false
        }
    }
}
