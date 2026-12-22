import Foundation

/// Fetches songs with `Helper/download.sh`.
struct DownloadHelper {
    enum Problem: Equatable {
        case notInstalled
        case missingTools([String])

        var advice: String {
            switch self {
            case .notInstalled: "The download helper isn’t installed. Running build.sh puts it in place."
            case .missingTools(let tools):
                "Downloads need \(tools.formatted(.list(type: .and))). With Homebrew, run: brew install \(tools.joined(separator: " "))"
            }
        }
    }

    static func problem() async -> Problem? {
        var missing: [String] = []
        do {
            try await HelperScript.download.run(["check"], input: Pipe()) { line in
                if line.hasPrefix("missing ") { missing.append(String(line.dropFirst(8))) }
            }
        } catch {
            return .notInstalled
        }
        return missing.isEmpty ? nil : .missingTools(missing)
    }

    /// Returns the finished file. Cancelling the task stops the download.
    static func download(_ videoID: String, as format: DownloadFormat, progress: (Double) -> Void) async throws -> URL {
        // The script stops when this closes, which also happens if the app quits.
        let input = Pipe()
        var file: URL?
        try await withTaskCancellationHandler {
            try await HelperScript.download.run([videoID, format.rawValue], input: input) { line in
                if line.hasPrefix("FILE ") {
                    file = URL(filePath: String(line.dropFirst(5)))
                } else if line.hasPrefix("PROGRESS "), let percent = Double(line.dropFirst(9).trimmingCharacters(in: CharacterSet(charactersIn: " %"))) {
                    progress(percent / 100)
                }
            }
        } onCancel: {
            try? input.fileHandleForWriting.close()
        }
        try Task.checkCancellation()
        guard let file else { throw HelperScript.Failure.reported("The download finished without a file.") }
        return file
    }
}
