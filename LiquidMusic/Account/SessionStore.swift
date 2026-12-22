import Foundation
import OSLog
import Security
import WebKit

/// Where the Google session is kept: the Keychain on disk, and WebKit's memory while the app runs.
/// Google signs people in on its own page, so the session is cookies. The app never sees a password.
final class SessionStore: NSObject {
    static let shared = SessionStore()

    /// Shared by the player and the sign-in page. Nothing in it reaches the disk.
    let webData = WKWebsiteDataStore.nonPersistent()
    /// Why the session won't be there next time, if it couldn't be saved.
    private(set) var saveError: String?

    private var restoring: Task<Void, Never>?
    private var saving: Task<Void, Never>?
    private var saved: Data?
    private let log = Logger(subsystem: "app.liquidmusic", category: "session")

    /// Puts the saved session in place. Anything that needs cookies waits for this first.
    func restored() async {
        if let restoring { return await restoring.value }
        let task = Task { await restore() }
        restoring = task
        await task.value
    }

    func cookies() async -> [HTTPCookie] {
        await restored()
        return await webData.httpCookieStore.allCookies()
    }

    func signOut() async {
        await restored()
        saving?.cancel()
        await webData.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
        saving?.cancel()
        saved = nil
        await Keychain.delete(.session)
        await Keychain.delete(.profile)
    }

    private func restore() async {
        let store = webData.httpCookieStore
        if let data = await Keychain.read(.session), let cookies = try? JSONDecoder().decode([SavedCookie].self, from: data) {
            for cookie in cookies.compactMap(\.cookie) { await store.setCookie(cookie) }
            saved = data
        } else {
            await adoptOldSession()
        }
        store.add(self)
    }

    /// Earlier versions left the session in WebKit's own files. It moves over once, and only then do they go.
    private func adoptOldSession() async {
        let old = WKWebsiteDataStore.default()
        let cookies = await old.httpCookieStore.allCookies().filter(SavedCookie.isGoogle)
        guard !cookies.isEmpty else { return }
        for cookie in cookies { await webData.httpCookieStore.setCookie(cookie) }
        guard await save() else { return }
        await old.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
        log.notice("Moved the session into the Keychain")
    }

    @discardableResult private func save() async -> Bool {
        let cookies = await webData.httpCookieStore.allCookies()
            .filter(SavedCookie.isGoogle)
            .map(SavedCookie.init)
            .sorted { ($0.domain, $0.path, $0.name) < ($1.domain, $1.path, $1.name) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard !Task.isCancelled, let data = try? encoder.encode(cookies) else { return false }
        guard data != saved else { return true }
        let status = await Keychain.write(data, to: .session)
        saveError = status == errSecSuccess ? nil : SecCopyErrorMessageString(status, nil) as String? ?? "Error \(status)"
        if let saveError { log.error("Keychain save failed: \(saveError, privacy: .public)") }
        guard status == errSecSuccess else { return false }
        saved = data
        return true
    }
}

extension SessionStore: WKHTTPCookieStoreObserver {
    /// Google renews its cookies in bursts, so this waits for a quiet moment.
    func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        saving?.cancel()
        saving = Task {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            await save()
        }
    }
}

private struct SavedCookie: Codable {
    let name, value, domain, path: String
    let expires: Date?
    let isSecure, isHTTPOnly: Bool
    let sameSite: String?

    init(_ cookie: HTTPCookie) {
        name = cookie.name
        value = cookie.value
        domain = cookie.domain
        path = cookie.path
        expires = cookie.expiresDate
        isSecure = cookie.isSecure
        isHTTPOnly = cookie.isHTTPOnly
        sameSite = cookie.sameSitePolicy?.rawValue
    }

    var cookie: HTTPCookie? {
        var properties: [HTTPCookiePropertyKey: Any] = [.name: name, .value: value, .domain: domain, .path: path]
        properties[.expires] = expires
        if isSecure { properties[.secure] = "TRUE" }
        if isHTTPOnly { properties[HTTPCookiePropertyKey("HttpOnly")] = "TRUE" }
        properties[.sameSitePolicy] = sameSite
        return HTTPCookie(properties: properties)
    }

    /// Google's sign-in spans its country sites, such as google.co.in. Nothing else is worth keeping.
    static func isGoogle(_ cookie: HTTPCookie) -> Bool {
        let parts = cookie.domain.split(separator: ".")
        return parts.contains("google") || parts.suffix(2) == ["youtube", "com"]
    }
}

/// This app's own entries in the login keychain. macOS lets no other app read them without asking.
nonisolated enum Keychain {
    enum Item: String { case session = "Google session", profile = "Google profile" }

    private static func query(_ item: Item) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: Bundle.main.bundleIdentifier ?? "app.liquidmusic.LiquidMusic",
            kSecAttrAccount: item.rawValue,
        ]
    }

    // The Keychain may stop to ask the user something, so none of this runs on the main thread.

    @concurrent static func read(_ item: Item) async -> Data? {
        var query = query(item)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        return SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess ? result as? Data : nil
    }

    @concurrent static func write(_ data: Data, to item: Item) async -> OSStatus {
        let status = SecItemUpdate(query(item) as CFDictionary, [kSecValueData: data] as CFDictionary)
        guard status == errSecItemNotFound else { return status }
        var new = query(item)
        new[kSecValueData] = data
        new[kSecAttrLabel] = "Liquid Music: \(item.rawValue)"
        return SecItemAdd(new as CFDictionary, nil)
    }

    @concurrent static func delete(_ item: Item) async {
        SecItemDelete(query(item) as CFDictionary)
    }
}
