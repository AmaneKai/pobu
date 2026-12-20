import AppKit

/// Finds files by name. Results arrive later, unlike an `AnswerProvider`.
@MainActor
protocol FileSearching: AnyObject {
    /// Cancels any earlier search, then calls `completion` once unless cancelled.
    /// With `contents`, matches the text inside files and not their names.
    func search(
        _ query: String, contents: Bool,
        completion: @escaping @MainActor ([SearchResult]) -> Void)
    func cancel()
}

/// Asks Spotlight for files in the home folder.
@MainActor
final class SpotlightFileSearch: FileSearching {
    private static let examined = 1000
    /// How many content matches can be scrolled through.
    private static let listed = 100
    /// How many of the best names get their last-used date read, which is slow to do for all.
    private static let dated = 40

    private let home = FileManager.default.homeDirectoryForCurrentUser
    private var query: NSMetadataQuery?
    private var observer: NSObjectProtocol?
    private var delay: Task<Void, Never>?

    func search(
        _ text: String, contents: Bool,
        completion: @escaping @MainActor ([SearchResult]) -> Void
    ) {
        cancel()
        delay = Task { [weak self] in
            // Wait for a pause in typing.
            try? await Task.sleep(for: .milliseconds(40))
            guard !Task.isCancelled else { return }
            self?.start(text, contents: contents, completion: completion)
        }
    }

    func cancel() {
        delay?.cancel()
        query?.stop()
        query = nil
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
    }

    private func start(
        _ text: String, contents: Bool,
        completion: @escaping @MainActor ([SearchResult]) -> Void
    ) {
        let query = NSMetadataQuery()
        query.searchScopes = [NSMetadataQueryUserHomeScope]
        query.predicate = NSPredicate(
            format: "%K CONTAINS[cd] %@",
            contents ? "kMDItemTextContent" : NSMetadataItemFSNameKey, text)
        // Spotlight sorts all matches, so the newest are found however many there are.
        if contents {
            query.sortDescriptors = [
                NSSortDescriptor(key: NSMetadataItemFSContentChangeDateKey, ascending: false)
            ]
        }
        observer = NotificationCenter.default.addObserver(
            forName: .NSMetadataQueryDidFinishGathering, object: query, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.finish(text, contents: contents, completion: completion)
            }
        }
        self.query = query
        query.start()
    }

    private func finish(
        _ text: String, contents: Bool,
        completion: @MainActor ([SearchResult]) -> Void
    ) {
        guard let query else { return }
        query.disableUpdates()
        if contents {
            let newest = newestMatches(of: query)
            cancel()
            completion(
                newest.map {
                    Self.result($0, home: home, section: SearchResult.contentsSection)
                })
            return
        }
        var items: [String: NSMetadataItem] = [:]
        let files = (0..<min(query.resultCount, Self.examined)).compactMap { index -> FoundFile? in
            guard let item = query.result(at: index) as? NSMetadataItem,
                let path = item.value(forAttribute: NSMetadataItemPathKey) as? String
            else { return nil }
            items[path] = item
            return FoundFile(url: URL(fileURLWithPath: path), lastUsed: .distantPast)
        }
        // Rank by name first, then date only the front runners and rank those again.
        let best = FileRanker.rank(files, query: text, home: home).prefix(Self.dated).map { file in
            let used = items[file.url.path]?.value(forAttribute: "kMDItemLastUsedDate") as? Date
            return FoundFile(url: file.url, lastUsed: used ?? .distantPast)
        }
        cancel()
        let ranked = FileRanker.rank(best, query: text, home: home)
        completion(ranked.prefix(8).map { Self.result($0.url, home: home) })
    }

    /// Takes matches in Spotlight’s order, skipping noise, until the list is full.
    private func newestMatches(of query: NSMetadataQuery) -> [URL] {
        var newest: [URL] = []
        for index in 0..<query.resultCount where newest.count < Self.listed {
            guard let item = query.result(at: index) as? NSMetadataItem,
                let path = item.value(forAttribute: NSMetadataItemPathKey) as? String
            else { continue }
            let file = FoundFile(url: URL(fileURLWithPath: path))
            if !FileRanker.rank([file], query: "", home: home).isEmpty {
                newest.append(file.url)
            }
        }
        return newest
    }

    static func result(
        _ url: URL, home: URL, section: String = SearchResult.filesSection
    ) -> SearchResult {
        var folder = url.deletingLastPathComponent().path
        if folder.hasPrefix(home.path) {
            folder = "~" + folder.dropFirst(home.path.count)
        }
        return SearchResult(
            id: url.path,
            title: url.lastPathComponent,
            subtitle: folder,
            section: section,
            icon: .file(url),
            copyText: url.path,
            fileURL: url,
            action: { NSWorkspace.shared.open(url) }
        )
    }
}
