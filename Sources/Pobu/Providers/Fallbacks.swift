import AppKit

/// Other things to do with what was typed, listed under `Use “…” with…`.
enum Fallbacks {
    static func results(
        for query: String,
        includeFiles: Bool,
        open: @escaping @MainActor @Sendable (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) -> [SearchResult] {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty,
            let encoded = typed.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
        else { return [] }

        func row(
            _ title: String,
            from: String? = nil,
            kind: String,
            symbol: String,
            searchesFiles: Bool = false,
            url: String? = nil
        ) -> SearchResult {
            let target = url.flatMap { URL(string: $0) }
            return SearchResult(
                id: "fallback:\(title)",
                title: title,
                subtitle: from,
                kind: kind,
                section: "Use “\(typed)” with…",
                icon: .symbol(symbol),
                searchesFiles: searchesFiles,
                action: {
                    if let target { open(target) }
                }
            )
        }

        var rows: [SearchResult] = []
        if includeFiles {
            rows.append(
                row(
                    "Search Files", from: "File Search", kind: "Command",
                    symbol: "doc.text.magnifyingglass", searchesFiles: true))
        }
        rows.append(
            row(
                "Define Word", from: "Dictionary", kind: "Command", symbol: "book",
                url: "dict://\(encoded)"))
        return rows
    }
}
