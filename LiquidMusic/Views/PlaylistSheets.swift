import InnertubeKit
import SwiftUI

struct PlaylistSheetView: View {
    let sheet: PlaylistSheet

    var body: some View {
        switch sheet {
        case .create(let tracks): PlaylistForm(tracks: tracks)
        case .edit(let id, let details): PlaylistForm(editing: id, details: details)
        case .add(let track): AddToPlaylistView(track: track)
        case .invite(let id, let details, let isCollaborative): InviteView(id: id, details: details, isCollaborative: isCollaborative)
        case .join(let link): JoinPlaylistView(link: link)
        }
    }
}

/// Creates a playlist, or edits an existing one.
private struct PlaylistForm: View {
    var editing: String?
    var tracks: [Track] = []
    @State var details = PlaylistDetails()

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    @State private var problem: String?
    @FocusState private var isTitleFocused: Bool

    private var title: String { details.title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Form {
            SwiftUI.Section {
                TextField("Name", text: $details.title).focused($isTitleFocused)
                TextField("Description", text: $details.description, axis: .vertical).lineLimit(2...5)
                Picker("Visible to", selection: $details.privacy) {
                    ForEach(PlaylistPrivacy.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            } header: {
                Text(editing == nil ? "New Playlist" : "Edit Playlist")
            } footer: {
                if let problem { ProblemLabel(problem) }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .toolbar {
            if editing == nil, tracks.isEmpty {
                ToolbarItem(placement: .destructiveAction) { Button("Join with a Link…") { app.playlistSheet = .join(link: "") } }
            }
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button(editing == nil ? "Create" : "Save", action: save).disabled(title.isEmpty || isSaving)
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private func save() {
        isSaving = true
        problem = nil
        var details = details
        details.title = title
        Task {
            do {
                if let editing {
                    try await app.playlists.update(details, id: editing)
                } else {
                    let id = try await app.playlists.create(details, adding: tracks)
                    // With a song in hand, stay where that song is.
                    if tracks.isEmpty { app.section = .playlist(id: id) }
                }
                dismiss()
            } catch {
                problem = error.localizedDescription
                isSaving = false
            }
        }
    }
}

private struct AddToPlaylistView: View {
    let track: Track

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var options: [PlaylistOption]?
    @State private var addingTo: PlaylistOption.ID?
    @State private var problem: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ArtworkView(artwork: track.artwork, width: 44, cornerRadius: 6)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Add to Playlist").font(.headline)
                    Text(track.title).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            Divider()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            if let problem { ProblemLabel(problem).padding(12) }
        }
        .frame(width: 380, height: 420)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .primaryAction) {
                Button("New Playlist…") { app.playlistSheet = .create(adding: [track]) }
            }
        }
        .task {
            do {
                options = try await app.client.playlistOptions(for: track.videoID)
            } catch where !error.isCancellation {
                options = []
                problem = error.localizedDescription
            } catch {}
        }
    }

    @ViewBuilder private var content: some View {
        if let options, options.isEmpty {
            ContentUnavailableView(
                "No playlists to add to", systemImage: "music.note.list",
                description: Text("Create one, and this song goes straight in.")
            )
        } else if let options {
            List(options) { option in
                Button { add(to: option) } label: {
                    HStack(spacing: 10) {
                        ArtworkView(artwork: option.artwork, width: 36, cornerRadius: 5)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(option.title).lineLimit(1)
                            if let subtitle = option.subtitle {
                                Text(subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                        if addingTo == option.id { ProgressView().controlSize(.small) }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(addingTo != nil)
            }
        } else {
            ProgressView()
        }
    }

    private func add(to option: PlaylistOption) {
        addingTo = option.id
        problem = nil
        Task {
            do {
                try await app.playlists.add(track, to: option.id)
                dismiss()
            } catch InnertubeError.changeRefused {
                problem = "“\(option.title)” didn’t take this song. It may already be in there."
            } catch {
                problem = error.localizedDescription
            }
            addingTo = nil
        }
    }
}

/// Shares a playlist with people who can then change it.
private struct InviteView: View {
    let id: String
    let details: PlaylistDetails
    @State var isCollaborative: Bool

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var invite: PlaylistInvite?
    @State private var isBusy = false
    @State private var didCopy = false
    @State private var confirmsStop = false
    @State private var problem: String?

    var body: some View {
        Form {
            SwiftUI.Section {
                if let invite {
                    LabeledContent("Invite link") {
                        Text(invite.url.absoluteString).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                    }
                    HStack {
                        Button(didCopy ? "Copied" : "Copy Link", systemImage: didCopy ? "checkmark" : "link") {
                            NSPasteboard.copy(invite.url.absoluteString)
                            didCopy = true
                        }
                        ShareLink(item: invite.url) { Label("Share…", systemImage: "square.and.arrow.up") }
                    }
                } else {
                    Button("Create Invite Link", systemImage: "person.badge.plus") {
                        run { invite = try await app.playlists.invite(to: id, details: details); isCollaborative = true }
                    }
                    .disabled(isBusy)
                }
                if isCollaborative {
                    Button("Stop Collaborating…", systemImage: "person.badge.minus", role: .destructive) { confirmsStop = true }
                        .disabled(isBusy)
                }
            } header: {
                Text("Collaborate on “\(details.title)”")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(explanation).frame(maxWidth: .infinity, alignment: .leading)
                    if let problem { ProblemLabel(problem) }
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        .confirmationDialog("Stop collaborating on “\(details.title)”?", isPresented: $confirmsStop) {
            Button("Stop Collaborating", role: .destructive) {
                run { try await app.playlists.stopCollaboration(on: id); invite = nil; isCollaborative = false }
            }
        } message: {
            Text("Only you will be able to change this playlist.")
        }
    }

    private var explanation: String {
        let rule = "Anyone with an invite link can join and change the songs. They need a YouTube Music account."
        return invite == nil && details.privacy == .private
            ? rule + " This playlist is private, so creating a link also makes it visible to anyone with the link." : rule
    }

    private func run(_ change: @escaping () async throws -> Void) {
        isBusy = true
        problem = nil
        didCopy = false
        Task {
            do { try await change() } catch { problem = error.localizedDescription }
            isBusy = false
        }
    }
}

private struct JoinPlaylistView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State var link: String
    @State private var isJoining = false
    @State private var problem: String?

    private var invite: PlaylistInvite? { PlaylistInvite(link) }

    var body: some View {
        Form {
            SwiftUI.Section {
                TextField("Invite link", text: $link, prompt: Text("https://music.youtube.com/playlist?…"))
            } header: {
                Text("Join a Playlist")
            } footer: {
                if let problem {
                    ProblemLabel(problem)
                } else if !link.isEmpty, invite == nil {
                    ProblemLabel("That isn’t a playlist invite link.")
                } else {
                    Text("Paste a link someone sent you to add songs to their playlist.").frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Join", action: join).disabled(invite == nil || isJoining) }
        }
    }

    private func join() {
        guard let invite else { return }
        isJoining = true
        problem = nil
        Task {
            do {
                try await app.playlists.join(invite)
                dismiss()
                app.open(PlaylistLibrary.endpoint(for: invite.playlistID))
            } catch {
                problem = "You couldn’t join. The link may have expired, or you may already be in this playlist."
                isJoining = false
            }
        }
    }
}

private struct ProblemLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension PlaylistPrivacy {
    var label: String {
        switch self {
        case .private: "Only you"
        case .unlisted: "Anyone with the link"
        case .public: "Everyone"
        }
    }
}
