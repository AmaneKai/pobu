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

    /// Extra text for a result shown as a large card instead of a row.
    struct Card: Sendable, Equatable {
        /// The small heading above the card, such as "Calculator" or "Units".
        let label: String
        let input: String
        let inputCaption: String
        let answerCaption: String

        init(
            label: String = "Calculator",
            input: String,
            inputCaption: String,
            answerCaption: String
        ) {
            self.label = label
            self.input = input
            self.inputCaption = inputCaption
            self.answerCaption = answerCaption
        }
    }

    static let appsSection = "Results"
    static let filesSection = "Files"
    static let contentsSection = "Inside Files"
    static let moreSection = "More"

    let id: String
    let title: String
    let subtitle: String?
    /// Shown at the right edge of the row, such as "Application".
    let kind: String?
    /// Rows with the same section are listed under one heading.
    let section: String?
    /// The file that ⌘Return shows in Finder.
    let fileURL: URL?
    let icon: Icon
    /// Text that ⌘C copies when this result is selected, or `nil` if it has none.
    let copyText: String?
    let card: Card?
    /// Choosing this shows matching files in the bar instead of closing it.
    let searchesFiles: Bool
    /// Other forms of this answer, listed by Tab.
    let more: [SearchResult]
    let action: @MainActor @Sendable () -> Void

    init(
        id: String,
        title: String,
        subtitle: String? = nil,
        kind: String? = nil,
        section: String? = nil,
        icon: Icon,
        copyText: String? = nil,
        fileURL: URL? = nil,
        card: Card? = nil,
        searchesFiles: Bool = false,
        more: [SearchResult] = [],
        action: @escaping @MainActor @Sendable () -> Void
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.kind = kind
        self.section = section
        self.fileURL = fileURL
        self.icon = icon
        self.copyText = copyText
        self.card = card
        self.searchesFiles = searchesFiles
        self.more = more
        self.action = action
    }
}

extension SearchResult {
    /// A row under “More”. Enter or ⌘C copies it.
    static func conversion(
        _ text: String, name: String, symbol: String,
        copy: @escaping @MainActor @Sendable (String) -> Void
    ) -> SearchResult {
        SearchResult(
            id: "more \(name)",
            title: text,
            subtitle: name,
            section: moreSection,
            icon: .symbol(symbol),
            copyText: text,
            action: { copy(text) }
        )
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
