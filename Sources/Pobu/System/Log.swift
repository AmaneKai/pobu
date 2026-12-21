import Foundation
import os

/// Writes to standard error, which the login item points at `~/Library/Logs/pobu.log`.
/// Never pass typed text to it.
enum Log {
    static var fileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/pobu.log")
    }

    /// Rotating reopens `stderr`, so writers take turns.
    private static let lock = OSAllocatedUnfairLock()

    static func write(_ message: String) {
        lock.withLock {
            // Only when we are writing to the file, so a terminal run keeps printing there.
            if isStandardError(fileURL), rotate(fileURL) {
                freopen(fileURL.path, "a", stderr)
            }
            fputs("pobu: \(message)\n", stderr)
        }
    }

    /// Moves a log over the limit to `pobu.log.1`, replacing the last one.
    @discardableResult
    static func rotate(_ url: URL, limit: Int = 1_000_000) -> Bool {
        let manager = FileManager.default
        guard let size = try? manager.attributesOfItem(atPath: url.path)[.size] as? Int,
            size > limit
        else { return false }
        let old = url.appendingPathExtension("1")
        try? manager.removeItem(at: old)
        return (try? manager.moveItem(at: url, to: old)) != nil
    }

    private static func isStandardError(_ url: URL) -> Bool {
        var open = stat()
        var named = stat()
        guard fstat(STDERR_FILENO, &open) == 0, stat(url.path, &named) == 0 else { return false }
        return open.st_dev == named.st_dev && open.st_ino == named.st_ino
    }
}
