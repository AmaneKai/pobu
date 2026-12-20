import Foundation

/// Allows one running copy. The lock is released when the process ends, even after a crash.
final class InstanceLock {
    static var defaultURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Pobu/pobu.lock")
    }

    private let descriptor: Int32

    /// Returns `nil` if another copy holds the lock.
    init?(url: URL = defaultURL) {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        descriptor = open(url.path, O_CREAT | O_RDWR, 0o600)
        guard descriptor >= 0 else { return nil }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            close(descriptor)
            return nil
        }
    }

    deinit {
        close(descriptor)
    }
}
