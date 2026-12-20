import Foundation

/// A file Spotlight found.
struct FoundFile: Sendable, Equatable {
    let url: URL
    var lastUsed: Date = .distantPast
}

/// Drops noise from Spotlight's matches and orders the rest.
enum FileRanker {
    private static let noise: Set<String> = ["node_modules", "DerivedData", "Caches"]

    static func rank(_ files: [FoundFile], query: String, home: URL) -> [FoundFile] {
        let typed = query.lowercased()
        let homeDepth = home.pathComponents.count
        return files.filter { isWanted($0.url, homeDepth: homeDepth) }
            .map { (file: $0, match: match($0.url, typed)) }
            .sorted { lhs, rhs in
                if lhs.match != rhs.match { return lhs.match < rhs.match }
                if lhs.file.lastUsed != rhs.file.lastUsed {
                    return lhs.file.lastUsed > rhs.file.lastUsed
                }
                let left = lhs.file.url.pathComponents.count
                let right = rhs.file.url.pathComponents.count
                return left != right ? left < right : lhs.file.url.path < rhs.file.url.path
            }
            .map(\.file)
    }

    /// Hidden files, `~/Library`, caches, apps and the insides of apps are left out.
    private static func isWanted(_ url: URL, homeDepth: Int) -> Bool {
        let parts = Array(url.pathComponents.dropFirst(homeDepth))
        guard let first = parts.first, first != "Library" else { return false }
        return !parts.contains { $0.hasPrefix(".") || $0.hasSuffix(".app") || noise.contains($0) }
    }

    /// Lower is better: the exact name, the start of it, anywhere in it, then only in the contents.
    private static func match(_ url: URL, _ typed: String) -> Int {
        let name = url.lastPathComponent.lowercased()
        if name == typed || url.deletingPathExtension().lastPathComponent.lowercased() == typed {
            return 0
        }
        if name.hasPrefix(typed) { return 1 }
        return name.contains(typed) ? 2 : 3
    }
}
