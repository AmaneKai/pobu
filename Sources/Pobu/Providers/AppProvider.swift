import AppKit
import os

/// An installed macOS application bundle discovered on disk.
struct AppEntry: Sendable, Equatable {
    let name: String
    let url: URL
}

/// Searches installed macOS applications by fuzzy name match.
final class AppProvider: AnswerProvider {
    private let index: OSAllocatedUnfairLock<[AppEntry]>
    private let directories: [URL]
    private let extraApps: [URL]
    private let maxResults: Int
    private let openApp: @MainActor @Sendable (URL) -> Void

    static var defaultDirectories: [URL] {
        [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications", isDirectory: true),
        ]
    }

    /// Apps that live outside the scanned directories.
    static var defaultExtraApps: [URL] {
        [URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app", isDirectory: true)]
    }

    /// Finds `.app` bundles in each directory and one level of subfolders, plus `extraApps`.
    static func scan(
        directories: [URL] = defaultDirectories,
        extraApps: [URL] = defaultExtraApps
    ) -> [AppEntry] {
        var seen = Set<String>()
        var found: [AppEntry] = []

        func add(_ url: URL) {
            let key = url.resolvingSymlinksInPath().standardizedFileURL.path
            guard seen.insert(key).inserted else { return }
            found.append(AppEntry(name: url.deletingPathExtension().lastPathComponent, url: url))
        }

        func contents(of directory: URL) -> [URL] {
            // macOS flags some apps as hidden (Safari), so only dot files are skipped.
            let items =
                (try? FileManager.default.contentsOfDirectory(
                    at: directory,
                    includingPropertiesForKeys: [.isDirectoryKey]
                )) ?? []
            return items.filter { !$0.lastPathComponent.hasPrefix(".") }
        }

        for directory in directories {
            for item in contents(of: directory) {
                if item.pathExtension.lowercased() == "app" {
                    add(item)
                } else if (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory
                    == true
                {
                    for child in contents(of: item) where child.pathExtension.lowercased() == "app"
                    {
                        add(child)
                    }
                }
            }
        }
        for app in extraApps where FileManager.default.fileExists(atPath: app.path) {
            add(app)
        }
        return found
    }

    /// A fixed list of apps, which `rescan` leaves alone.
    init(
        apps: [AppEntry],
        maxResults: Int = 8,
        openApp: @escaping @MainActor @Sendable (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        self.index = OSAllocatedUnfairLock(initialState: apps)
        self.directories = []
        self.extraApps = []
        self.maxResults = maxResults
        self.openApp = openApp
    }

    init(
        directories: [URL] = AppProvider.defaultDirectories,
        extraApps: [URL] = AppProvider.defaultExtraApps,
        maxResults: Int = 8,
        openApp: @escaping @MainActor @Sendable (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        let apps = Self.scan(directories: directories, extraApps: extraApps)
        self.index = OSAllocatedUnfairLock(initialState: apps)
        self.directories = directories
        self.extraApps = extraApps
        self.maxResults = maxResults
        self.openApp = openApp
    }

    /// Reads the folders again, to pick up installed and removed apps.
    func rescan() {
        guard !directories.isEmpty else { return }
        let apps = Self.scan(directories: directories, extraApps: extraApps)
        index.withLock { $0 = apps }
    }

    var iconURLs: [URL] { index.withLock { $0 }.map(\.url) }

    func answer(for query: String) -> [SearchResult]? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let apps = index.withLock { $0 }
        let matches = apps.compactMap { app -> (app: AppEntry, score: Int)? in
            FuzzyMatcher.score(query: trimmed, candidate: app.name).map { (app, $0) }
        }
        guard !matches.isEmpty else { return nil }

        let openApp = self.openApp
        return matches.sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            let order = lhs.app.name.localizedCaseInsensitiveCompare(rhs.app.name)
            if order != .orderedSame { return order == .orderedAscending }
            return lhs.app.url.path < rhs.app.url.path
        }
        .prefix(maxResults)
        .map { match in
            SearchResult(
                id: match.app.url.path,
                title: match.app.name,
                icon: .file(match.app.url),
                action: { openApp(match.app.url) }
            )
        }
    }
}
