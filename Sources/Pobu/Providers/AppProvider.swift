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
    private let usage: UsageStore?
    private let showRecent: OSAllocatedUnfairLock<Bool>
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

    private static func isApp(_ url: URL) -> Bool {
        url.pathExtension.lowercased() == "app"
    }

    private static func contents(of directory: URL) -> [URL] {
        // macOS flags some apps as hidden (Safari), so only dot files are skipped.
        let items =
            (try? FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        return items.filter { !$0.lastPathComponent.hasPrefix(".") }
    }

    /// The apps in a folder and in its subfolders, one level down.
    private static func appBundles(in directory: URL) -> [URL] {
        contents(of: directory).flatMap { item -> [URL] in
            if isApp(item) { return [item] }
            let values = try? item.resourceValues(forKeys: [.isDirectoryKey])
            guard values?.isDirectory == true else { return [] }
            return contents(of: item).filter(isApp)
        }
    }

    /// Finds `.app` bundles in each directory and one level of subfolders, plus `extraApps`.
    static func scan(
        directories: [URL] = defaultDirectories,
        extraApps: [URL] = defaultExtraApps
    ) -> [AppEntry] {
        var seen = Set<String>()
        var found: [AppEntry] = []
        let extra = extraApps.filter { FileManager.default.fileExists(atPath: $0.path) }

        for url in directories.flatMap(appBundles) + extra {
            let key = url.resolvingSymlinksInPath().standardizedFileURL.path
            guard seen.insert(key).inserted else { continue }
            found.append(AppEntry(name: url.deletingPathExtension().lastPathComponent, url: url))
        }
        return found
    }

    /// A fixed list of apps, which `rescan` leaves alone.
    init(
        apps: [AppEntry],
        usage: UsageStore? = nil,
        showRecent: Bool = true,
        maxResults: Int = 8,
        openApp: @escaping @MainActor @Sendable (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        self.usage = usage
        self.showRecent = OSAllocatedUnfairLock(initialState: showRecent)
        self.index = OSAllocatedUnfairLock(initialState: apps)
        self.directories = []
        self.extraApps = []
        self.maxResults = maxResults
        self.openApp = openApp
    }

    init(
        directories: [URL] = AppProvider.defaultDirectories,
        extraApps: [URL] = AppProvider.defaultExtraApps,
        usage: UsageStore? = nil,
        showRecent: Bool = true,
        maxResults: Int = 8,
        openApp: @escaping @MainActor @Sendable (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        let apps = Self.scan(directories: directories, extraApps: extraApps)
        self.usage = usage
        self.showRecent = OSAllocatedUnfairLock(initialState: showRecent)
        self.index = OSAllocatedUnfairLock(initialState: apps)
        self.directories = directories
        self.extraApps = extraApps
        self.maxResults = maxResults
        self.openApp = openApp
    }

    func setShowRecent(_ value: Bool) {
        showRecent.withLock { $0 = value }
    }

    /// Waits until the launches recorded so far are on disk.
    func saveUsage() {
        usage?.flush()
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
        let apps = index.withLock { $0 }
        let history = usage?.all ?? [:]
        let found = trimmed.isEmpty ? recent(apps, history) : matches(trimmed, apps, history)
        return found.isEmpty ? nil : found.prefix(maxResults).map(result)
    }

    /// Apps opened through Pobu, newest first.
    private func recent(_ apps: [AppEntry], _ history: [String: UsageStore.Usage]) -> [AppEntry] {
        guard showRecent.withLock({ $0 }) else { return [] }
        return apps.compactMap { app in history[app.url.path].map { (app, $0.lastUsed) } }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    private func matches(
        _ query: String,
        _ apps: [AppEntry],
        _ history: [String: UsageStore.Usage]
    ) -> [AppEntry] {
        let scored = apps.compactMap { app -> (app: AppEntry, score: Int, lastUsed: Date)? in
            guard let score = FuzzyMatcher.score(query: query, candidate: app.name) else {
                return nil
            }
            // The boost stays below any name bonus, so a clearly better name still wins.
            let used = history[app.url.path]
            return (app, score + min(used?.count ?? 0, 10), used?.lastUsed ?? .distantPast)
        }
        return scored.sorted { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            if lhs.lastUsed != rhs.lastUsed { return lhs.lastUsed > rhs.lastUsed }
            let order = lhs.app.name.localizedCaseInsensitiveCompare(rhs.app.name)
            if order != .orderedSame { return order == .orderedAscending }
            return lhs.app.url.path < rhs.app.url.path
        }
        .map(\.app)
    }

    private func result(_ app: AppEntry) -> SearchResult {
        let openApp = self.openApp
        let usage = self.usage
        return SearchResult(
            id: app.url.path,
            title: app.name,
            kind: "Application",
            section: SearchResult.appsSection,
            icon: .file(app.url),
            fileURL: app.url,
            action: {
                usage?.record(app.url.path)
                openApp(app.url)
            }
        )
    }
}
