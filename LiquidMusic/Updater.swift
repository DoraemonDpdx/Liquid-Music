import AppKit
import CryptoKit
import InnertubeKit
import Observation

/// Looks on GitHub for a newer Liquid Music once a day, and installs it when asked.
@Observable
final class Updater {
    static let shared = Updater()
    private static let api = URL(string: "https://api.github.com/repos/DoraemonDpdx/Liquid-Music/releases/latest")!
    private static let downloads = "https://github.com/DoraemonDpdx/Liquid-Music/releases/download/"
    private static let dismissedKey = "dismissedUpdate"

    struct Release: Decodable, Equatable {
        struct Asset: Decodable, Equatable {
            let name: String
            let size: Int
            let digest: String?
            let link: URL

            enum CodingKeys: String, CodingKey { case name, size, digest, link = "browser_download_url" }
        }

        let tag: String
        let page: URL
        let notes: String?
        let assets: [Asset]
        var version: String { String(tag.drop { !$0.isNumber }) }

        enum CodingKeys: String, CodingKey { case tag = "tag_name", page = "html_url", notes = "body", assets }

        func asset(_ type: String) -> Asset? { assets.first { $0.name.hasSuffix(type) } }
    }

    enum State: Equatable {
        case upToDate
        case checking
        case ready(Release)
        case downloading(Release, Double)
        case installing(Release)
        /// The installer is open in Finder, for the user to finish.
        case opened(Release)
        case failed(String)
    }

    private(set) var state = State.upToDate
    private(set) var checkedAt: Date?
    /// The full screen over the main window.
    private(set) var isShown = false
    var isAutomatic = UserDefaults.standard.object(forKey: "checksForUpdates") as? Bool ?? true {
        didSet { UserDefaults.standard.set(isAutomatic, forKey: "checksForUpdates") }
    }
    @ObservationIgnored private var watching: Task<Void, Never>?
    @ObservationIgnored private var installing: Task<Void, Never>?

    static var current: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0" }
    /// A sandboxed app can't replace itself. Without the helper, it opens the new installer instead.
    var installsItself: Bool { HelperScript.update.isInstalled }

    var available: Release? {
        switch state {
        case .ready(let release), .downloading(let release, _), .installing(let release), .opened(let release): release
        case .upToDate, .checking, .failed: nil
        }
    }

    var isBusy: Bool {
        switch state {
        case .checking, .downloading, .installing: true
        case .upToDate, .ready, .opened, .failed: false
        }
    }

    /// Checks now and then daily, for as long as the app runs.
    func start() {
        guard watching == nil else { return }
        watching = Task {
            while !Task.isCancelled {
                if isAutomatic { await check(quietly: true) }
                try? await Task.sleep(for: .seconds(24 * 60 * 60))
            }
        }
    }

    /// Shows the screen, and looks again unless something is already on its way.
    func open() {
        isShown = true
        if available == nil { Task { await check() } }
    }

    /// Puts the screen away. It returns by itself only for a newer version.
    func later() {
        isShown = false
        if let release = available { UserDefaults.standard.set(release.version, forKey: Self.dismissedKey) }
        if case .failed = state { state = .upToDate }
    }

    func check(quietly: Bool = false) async {
        guard !isBusy else { return }
        let before = state
        state = .checking
        var request = URLRequest(url: Self.api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            // 404 means nothing has been published.
            guard status == 200 || status == 404 else { throw UpdateProblem("GitHub didn’t answer (\(status)). Try again later.") }
            checkedAt = .now
            guard status == 200, case let latest = try JSONDecoder().decode(Release.self, from: data),
                  latest.version.compare(Self.current, options: .numeric) == .orderedDescending else {
                state = .upToDate
                return
            }
            state = .ready(latest)
            if latest.version != UserDefaults.standard.string(forKey: Self.dismissedKey) { isShown = true }
        } catch {
            // Offline at launch isn't worth a message.
            state = quietly ? before : .failed(error.localizedDescription)
        }
    }

    func install() {
        guard let release = available, !isBusy else { return }
        isShown = true
        installing = Task {
            do {
                if installsItself { try await replaceApp(with: release) } else { try await openInstaller(of: release) }
            } catch where !error.isCancellation {
                state = .failed(error.localizedDescription)
            } catch {
                state = .ready(release)
            }
        }
    }

    /// The helper downloads, checks, and swaps the app, then opens the new one.
    private func replaceApp(with release: Release) async throws {
        state = .downloading(release, 0)
        var isDone = false
        try await HelperScript.update.run([release.version, Bundle.main.bundlePath, "\(ProcessInfo.processInfo.processIdentifier)"], input: Pipe()) { line in
            if let percent = line.split(separator: " ").last.flatMap({ Double($0) }), line.hasPrefix("PROGRESS") {
                state = .downloading(release, min(percent / 100, 1))
            } else if line == "INSTALLING" {
                state = .installing(release)
            } else if line == "DONE" {
                isDone = true
            }
        }
        guard isDone else { throw UpdateProblem("The update didn’t finish.") }
        NSApp.terminate(nil)
    }

    private func openInstaller(of release: Release) async throws {
        guard let asset = release.asset(".dmg"), asset.link.absoluteString.hasPrefix(Self.downloads) else {
            NSWorkspace.shared.open(release.page)
            state = .opened(release)
            return
        }
        state = .downloading(release, 0)
        let file = FileManager.default.temporaryDirectory.appending(path: "Liquid Music \(release.version).dmg")
        try await Self.fetch(asset.link, to: file) { self.state = .downloading(release, $0) }
        guard let digest = asset.digest, try await Self.sha256(of: file) == digest else {
            try? FileManager.default.removeItem(at: file)
            throw UpdateProblem("The download didn’t match its checksum, so it was thrown away.")
        }
        NSWorkspace.shared.open(file)
        state = .opened(release)
    }

    private static func fetch(_ link: URL, to file: URL, onProgress: (Double) -> Void) async throws {
        let (steps, step) = AsyncThrowingStream.makeStream(of: Double.self)
        let task = URLSession.shared.downloadTask(with: link) { temporary, response, error in
            do {
                if let error { throw error }
                guard let temporary, (response as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateProblem("The update couldn’t be downloaded.") }
                try? FileManager.default.removeItem(at: file)
                // The temporary file is gone once this returns.
                try FileManager.default.moveItem(at: temporary, to: file)
                step.finish()
            } catch {
                step.finish(throwing: error)
            }
        }
        let watch = task.progress.observe(\.fractionCompleted) { progress, _ in step.yield(progress.fractionCompleted) }
        step.onTermination = { if case .cancelled = $0 { task.cancel() } }
        task.resume()
        defer { watch.invalidate() }
        for try await fraction in steps { onProgress(min(fraction, 1)) }
        try Task.checkCancellation()
    }

    @concurrent
    private static func sha256(of file: URL) async throws -> String {
        let hash = SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe))
        return "sha256:" + hash.map { String(format: "%02x", $0) }.joined()
    }
}

nonisolated struct UpdateProblem: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}
