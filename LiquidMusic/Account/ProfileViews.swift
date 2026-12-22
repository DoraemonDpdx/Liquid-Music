import InnertubeKit
import SwiftUI

/// The Google account's photo, or its initial until there is one.
struct ProfilePhoto: View {
    let profile: AccountInfo?
    let size: CGFloat

    var body: some View {
        Group {
            if let photo = profile?.photo {
                ArtworkView(artwork: photo, width: size, isRound: true)
            } else if let initial = profile?.name.first {
                Circle().fill(.tint).overlay {
                    Text(String(initial)).font(.system(size: size * 0.45, weight: .semibold)).foregroundStyle(.white)
                }
                .frame(width: size, height: size)
            } else {
                Image(systemName: "person.crop.circle.fill").resizable().foregroundStyle(.secondary).frame(width: size, height: size)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Marks an account that has Premium. YouTube Music doesn't say which of its two plans it is.
struct PremiumBadge: View {
    var body: some View {
        Label("Premium", systemImage: "crown.fill")
            .labelIconToTitleSpacing(3)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(LinearGradient(colors: [Color(red: 0.86, green: 0.1, blue: 0.24), Color(red: 0.62, green: 0.08, blue: 0.42)], startPoint: .leading, endPoint: .trailing), in: .capsule)
            .fixedSize()
            .accessibilityLabel("Premium member")
    }
}

/// Who is signed in, at the foot of the sidebar.
struct ProfileButton: View {
    /// Only the photo.
    var isCompact = false
    @Environment(AppModel.self) private var app
    @State private var showsCard = false
    @State private var isHovered = false

    var body: some View {
        if app.account.isSignedIn {
            let profile = app.account.profile
            Button { showsCard.toggle() } label: {
                HStack(spacing: 9) {
                    ProfilePhoto(profile: profile, size: 30)
                    if !isCompact {
                        VStack(alignment: .leading, spacing: profile?.isPremium == true ? 2 : 0) {
                            Text(profile?.name ?? "Signed in").fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.85)
                            if profile?.isPremium == true {
                                PremiumBadge()
                            } else if let detail = profile?.handle ?? profile?.email {
                                Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
                .padding(5)
                .background(.primary.opacity(isHovered || showsCard ? 0.08 : 0), in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .help(profile?.name ?? "Account")
            .accessibilityLabel("Account: \(profile?.name ?? "signed in")\(profile?.isPremium == true ? ", Premium member" : "")")
            .popover(isPresented: $showsCard, arrowEdge: .top) {
                ProfileCard(isPresented: $showsCard).environment(app)
            }
        } else {
            Button { app.showsSignIn = true } label: {
                Label("Sign In", systemImage: "person.crop.circle").frame(maxWidth: isCompact ? nil : .infinity)
            }
            .controlSize(.large)
        }
    }
}

private struct ProfileCard: View {
    @Binding var isPresented: Bool
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 8) {
                ProfilePhoto(profile: app.account.profile, size: 76)
                Text(app.account.name ?? "Signed in").font(.title3.bold()).multilineTextAlignment(.center)
                if app.account.profile?.isPremium == true { PremiumBadge() }
                VStack(spacing: 1) {
                    if let handle = app.account.profile?.handle { Text(handle) }
                    if let email = app.account.profile?.email { Text(email) }
                }
                .font(.callout)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            }
            HStack(spacing: 8) {
                shortcut(.likedSongs, "Likes")
                shortcut(.playlists, "Playlists")
                shortcut(.history, "History")
            }
            Divider()
            HStack {
                Link("Google Account", destination: URL(string: "https://myaccount.google.com")!)
                Spacer()
                Button("Sign Out") {
                    isPresented = false
                    Task { await app.account.signOut() }
                }
            }
        }
        .padding(18)
        .frame(width: 280)
    }

    private func shortcut(_ section: Section, _ title: String) -> some View {
        Button {
            isPresented = false
            app.showsNowPlaying = false
            app.section = section
            app.path = []
        } label: {
            VStack(spacing: 5) {
                Image(systemName: section.symbol).font(.title3).foregroundStyle(.tint).frame(height: 20)
                Text(title).font(.callout)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// The top of Home.
struct Greeting: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        // Noticed on the hour, for an app left open all day.
        TimelineView(.periodic(from: Calendar.current.dateInterval(of: .hour, for: .now)?.start ?? .now, by: 3600)) { context in
            HStack(spacing: 14) {
                if app.account.isSignedIn { ProfilePhoto(profile: app.account.profile, size: 46) }
                Text(text(at: context.date)).font(.largeTitle.bold()).lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 24)
    }

    private func text(at date: Date) -> String {
        let greeting = switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        default: "Good evening"
        }
        return app.account.firstName.map { "\(greeting), \($0)" } ?? greeting
    }
}
