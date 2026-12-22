import Foundation
import InnertubeKit
import Observation
import WebKit

/// Who is signed in. ``SessionStore`` keeps the session itself.
@Observable
final class Account: NSObject {
    private(set) var isSignedIn = false
    /// Google's name, photo, and handle for the account. Kept between launches, so it shows at once.
    private(set) var profile: AccountInfo?
    @ObservationIgnored var onChange: () -> Void = {}

    var name: String? { profile?.name }
    var firstName: String? { profile?.name.split(separator: " ").first.map(String.init) }

    override init() {
        super.init()
        SessionStore.shared.webData.httpCookieStore.add(self)
    }

    static func credentials() async -> SessionCredentials? {
        SessionCredentials(cookies: await SessionStore.shared.cookies())
    }

    func refresh() async {
        let signedIn = await Self.credentials() != nil
        guard signedIn != isSignedIn else { return }
        if signedIn, profile == nil, let data = await Keychain.read(.profile) {
            profile = try? JSONDecoder().decode(AccountInfo.self, from: data)
        }
        // Another change may have got here first.
        guard signedIn != isSignedIn else { return }
        isSignedIn = signedIn
        if !signedIn { profile = nil }
        onChange()
    }

    func loadProfile(from client: InnertubeClient) async {
        guard isSignedIn else { return }
        async let premium = client.hasPremium()
        guard var info = try? await client.account(), case let isPremium = await premium, isSignedIn else { return }
        info.isPremium = isPremium ?? profile?.isPremium
        guard info != profile else { return }
        profile = info
        if let data = try? JSONEncoder().encode(info) { _ = await Keychain.write(data, to: .profile) }
    }

    func signOut() async {
        await SessionStore.shared.signOut()
        await refresh()
    }
}

extension Account: WKHTTPCookieStoreObserver {
    func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        Task { await refresh() }
    }
}
