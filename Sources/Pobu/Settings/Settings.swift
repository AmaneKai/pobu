import Carbon
import Foundation

/// What `~/.config/pobu/config` can change. One setting per line, such as `hotkey opt+space`.
struct Settings: Equatable, Sendable {
    var hotKey = HotKey.defaultToggle
    var maxResults = 8
    var showRecent = true
    var files = true
    /// Target for a bare amount. `nil` means the Mac's currency.
    var defaultCurrency: String?
    var currencyFetch = true
    var currencyRefreshHours = 24

    static var fileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/pobu/config")
    }

    /// Reads the file. Without one, everything keeps its default.
    static func load(from url: URL = fileURL) -> (settings: Settings, warnings: [String]) {
        guard FileManager.default.fileExists(atPath: url.path) else { return (Settings(), []) }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return (Settings(), ["could not read \(url.path)"])
        }
        return parse(text)
    }

    /// A wrong line changes nothing and adds a warning that says which line and why.
    static func parse(_ text: String) -> (settings: Settings, warnings: [String]) {
        var settings = Settings()
        var warnings: [String] = []

        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
        {
            let words = line.split(whereSeparator: \.isWhitespace).map(String.init)
            guard let name = words.first, !name.hasPrefix("#") else { continue }
            if let problem = settings.apply(name, Array(words.dropFirst())) {
                warnings.append("config line \(index + 1): \(problem)")
            }
        }
        return (settings, warnings)
    }

    /// Returns what is wrong, or `nil` if the setting was applied.
    private mutating func apply(_ name: String, _ values: [String]) -> String? {
        if ["alias", "quicklink"].contains(name) {
            return "\(name) is not supported yet"
        }
        guard values.count == 1 else { return "\(name) takes one value" }
        let value = values[0].lowercased()

        switch name {
        case "hotkey":
            guard let key = HotKey(value) else {
                return "unknown hotkey '\(value)'. Use cmd, opt or ctrl plus a key"
            }
            hotKey = key
        case "max-results":
            guard let count = Int(value), (1...8).contains(count) else {
                return "max-results must be 1 to 8"
            }
            maxResults = count
        case "show-recent":
            guard value == "on" || value == "off" else { return "show-recent must be on or off" }
            showRecent = value == "on"
        case "files":
            guard value == "on" || value == "off" else { return "files must be on or off" }
            files = value == "on"
        case "default-currency":
            let code = value.uppercased()
            guard Locale.commonISOCurrencyCodes.contains(code) else {
                return "unknown currency '\(value)'"
            }
            defaultCurrency = code
        case "currency":
            guard value == "on" || value == "off" else { return "currency must be on or off" }
            currencyFetch = value == "on"
        case "currency-refresh":
            guard let hours = Int(value), (1...720).contains(hours) else {
                return "currency-refresh must be 1 to 720 hours"
            }
            currencyRefreshHours = hours
        default:
            return "unknown setting '\(name)'"
        }
        return nil
    }
}
