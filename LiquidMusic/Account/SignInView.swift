import InnertubeKit
import SwiftUI
import WebKit

/// Google's own sign-in page. The address is always visible, so people can see where they are typing.
struct SignInView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var app
    @State private var host = "accounts.google.com"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(host, systemImage: "lock.fill")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Current site: \(host)")
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(12)
            Divider()
            SignInWebView(host: $host)
        }
        .frame(width: 520, height: 680)
        .onChange(of: app.account.isSignedIn) { _, signedIn in
            if signedIn { dismiss() }
        }
    }
}

private struct SignInWebView: NSViewRepresentable {
    @Binding var host: String

    func makeCoordinator() -> Coordinator { Coordinator(host: $host) }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = SessionStore.shared.webData
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.customUserAgent = InnertubeClient.userAgent
        view.navigationDelegate = context.coordinator
        var url = URLComponents(string: "https://accounts.google.com/ServiceLogin")!
        url.queryItems = [
            URLQueryItem(name: "service", value: "youtube"),
            URLQueryItem(name: "continue", value: "https://www.youtube.com/signin?action_handle_signin=true&app=desktop&next=https%3A%2F%2Fmusic.youtube.com%2F"),
        ]
        let page = URLRequest(url: url.url!)
        Task {
            await SessionStore.shared.restored()
            view.load(page)
        }
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let host: Binding<String>
        init(host: Binding<String>) { self.host = host }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            host.wrappedValue = webView.url?.host() ?? ""
        }
    }
}
