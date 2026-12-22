import Foundation

/// Runs one of the app's scripts outside the sandbox. macOS allows that for scripts in the app's own
/// Application Scripts folder, which the app can read but never write.
struct HelperScript {
    enum Failure: LocalizedError {
        case notInstalled
        case reported(String)

        var errorDescription: String? {
            switch self {
            case .notInstalled: "The helper isn’t installed. Running build.sh puts it in place."
            case .reported(let reason): reason
            }
        }
    }

    let name: String

    static let download = HelperScript(name: "download.sh")
    static let update = HelperScript(name: "update.sh")

    private var url: URL? {
        guard let folder = try? FileManager.default.url(for: .applicationScriptsDirectory, in: .userDomainMask, appropriateFor: nil, create: false) else { return nil }
        let url = folder.appending(path: name)
        return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
    }

    var isInstalled: Bool { url != nil }

    func run(_ arguments: [String], input: Pipe, onLine: (String) -> Void) async throws {
        guard let url else { throw Failure.notInstalled }
        let task = try NSUserUnixTask(url: url)
        let output = Pipe(), errors = Pipe()
        task.standardInput = input.fileHandleForReading
        task.standardOutput = output.fileHandleForWriting
        task.standardError = errors.fileHandleForWriting

        let exits = Self.start(task, arguments) {
            // Reading ends once nobody holds the other end.
            try? output.fileHandleForWriting.close()
            try? errors.fileHandleForWriting.close()
        }
        async let complaints = Self.lastError(errors.fileHandleForReading)
        for try await line in output.fileHandleForReading.bytes.lines { onLine(line) }
        let complaint = await complaints
        for await failure in exits {
            if let failure { throw Failure.reported(complaint ?? failure) }
        }
    }

    /// Reports how the script ended: `nil` when it went well.
    private static func start(_ task: NSUserUnixTask, _ arguments: [String], onExit: @escaping @Sendable () -> Void) -> AsyncStream<String?> {
        let (exits, exit) = AsyncStream.makeStream(of: String?.self)
        task.execute(withArguments: arguments) { error in
            onExit()
            exit.yield(error?.localizedDescription)
            exit.finish()
        }
        return exits
    }

    private static func lastError(_ handle: FileHandle) async -> String? {
        var last: String?
        do {
            for try await line in handle.bytes.lines where line.hasPrefix("ERROR:") {
                // "ERROR: [youtube] abc: Reason"
                last = line.replacing(/^ERROR:\s*(\[[^\]]+\]\s*[\w-]+:\s*)?/, with: "")
            }
        } catch {}
        return last
    }
}
