import Foundation
import os

/// Remembers which apps were opened through Pobu, how often and when.
final class UsageStore: Sendable {
    struct Usage: Codable, Equatable, Sendable {
        var count: Int
        var lastUsed: Date
    }

    static var defaultURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Pobu/usage.json")
    }

    private let fileURL: URL
    private let stored: OSAllocatedUnfairLock<[String: Usage]>
    private let writeQueue = DispatchQueue(label: "pobu.usage.write")

    /// A missing or broken file means an empty history.
    init(fileURL: URL = defaultURL) {
        self.fileURL = fileURL
        let saved = (try? Data(contentsOf: fileURL))
            .flatMap { try? JSONDecoder().decode([String: Usage].self, from: $0) }
        self.stored = OSAllocatedUnfairLock(initialState: saved ?? [:])
    }

    var all: [String: Usage] { stored.withLock { $0 } }

    func record(_ path: String, at date: Date = Date()) {
        stored.withLock { usage in
            usage[path] = Usage(count: (usage[path]?.count ?? 0) + 1, lastUsed: date)
        }
        writeQueue.async { [fileURL, stored] in
            let snapshot = stored.withLock { $0 }
            try? FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(snapshot).write(to: fileURL, options: .atomic)
        }
    }

    /// Waits for any queued writes to finish.
    func flush() {
        writeQueue.sync {}
    }
}
