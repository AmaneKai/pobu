import Foundation

/// A single item displayed in the launcher result list.
struct SearchResult: Sendable {
    /// Icon source for a search result, resolved to an `NSImage` by the UI.
    enum Icon: Sendable, Equatable {
        /// The icon for a file or application bundle at the given URL.
        case file(URL)
        /// An SF Symbol image by name.
        case symbol(String)
    }

    let id: String
    let title: String
    let subtitle: String?
    let icon: Icon
    let action: @MainActor @Sendable () -> Void

    init(
        id: String,
        title: String,
        subtitle: String? = nil,
        icon: Icon,
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.action = action
    }
}

/// Supplies ranked search results for a query string.
protocol AnswerProvider: Sendable {
    /// Files whose icons can appear in results, so they can be drawn ahead of time.
    var iconURLs: [URL] { get }

    /// Returns `nil` if the query is not handled or has no matches.
    func answer(for query: String) -> [SearchResult]?
}

extension AnswerProvider {
    var iconURLs: [URL] { [] }
}
