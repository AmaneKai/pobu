import AppKit

/// Something `pobu <command>` can ask for.
enum Command: String, CaseIterable {
    case toggle, show, hide, quit, dump
    case reloadConfig = "reload-config"
    case refreshRates = "refresh-rates"
    case debugLog = "debug-log"

    private static let notification = Notification.Name("dev.pobu.command")

    static var usage: String {
        "Usage: pobu [\(allCases.map(\.rawValue).joined(separator: "|"))]"
    }

    /// Runs in the short-lived copy started from the terminal. Returns its exit status.
    func run() -> Int32 {
        switch self {
        case .dump:
            print(Self.dumpText())
        case .debugLog:
            let log = (try? String(contentsOf: Log.fileURL, encoding: .utf8)) ?? ""
            print(log.split(separator: "\n").suffix(50).joined(separator: "\n"))
        default:
            // Holding the lock means there is nobody to tell.
            if InstanceLock() != nil {
                fputs("pobu: not running\n", stderr)
                return 1
            }
            if self == .reloadConfig {
                for warning in Settings.load().warnings {
                    fputs("pobu: \(warning)\n", stderr)
                }
            }
            if self == .refreshRates && !Settings.load().settings.currencyFetch {
                fputs("pobu: currency is off in the config\n", stderr)
                return 1
            }
            DistributedNotificationCenter.default().postNotificationName(
                Self.notification, object: rawValue, userInfo: nil, deliverImmediately: true)
        }
        return 0
    }

    /// Calls `handler` in the running copy whenever a command arrives.
    @MainActor
    static func listen(_ handler: @escaping @MainActor (Command) -> Void) -> NSObjectProtocol {
        DistributedNotificationCenter.default().addObserver(
            forName: notification, object: nil, queue: .main
        ) { note in
            guard let command = (note.object as? String).flatMap(Command.init) else { return }
            MainActor.assumeIsolated { handler(command) }
        }
    }

    static func dumpText(settings: Settings? = nil, warnings: [String]? = nil) -> String {
        let loaded = settings.map { ($0, warnings ?? []) } ?? Settings.load()
        let activeSettings = loaded.0
        let activeWarnings = loaded.1
        let rates =
            RateStore.shared.snapshot.map {
                "\($0.rates.count) currencies, fetched \($0.fetchedAt.formatted())"
            } ?? "none"
        let lines = [
            "running: \(InstanceLock() == nil ? "yes" : "no")",
            "config: \(Settings.fileURL.path)",
            "log: \(Log.fileURL.path)",
            "rates: \(rates)",
            "hotkey: \(activeSettings.hotKey.configName)",
            "max-results: \(activeSettings.maxResults)",
            "show-recent: \(activeSettings.showRecent ? "on" : "off")",
            "files: \(activeSettings.files ? "on" : "off")",
            "default-currency: \(activeSettings.defaultCurrency ?? "the Mac's")",
            "currency: \(activeSettings.currencyFetch ? "on" : "off")",
            "currency-refresh: \(activeSettings.currencyRefreshHours)",
        ]
        return (lines + activeWarnings.map { "warning: \($0)" }).joined(separator: "\n")
    }
}
