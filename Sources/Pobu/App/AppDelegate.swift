import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var settings: Settings
    private let showOnLaunch: Bool
    private var bar: BarController
    private var rateRefresh: Task<Void, Never>?
    private var commands: NSObjectProtocol?
    private lazy var hotKeyManager = HotKeyManager { [weak self] in
        self?.bar.toggle()
    }

    init(settings: Settings, showOnLaunch: Bool) {
        self.settings = settings
        self.showOnLaunch = showOnLaunch
        self.bar = BarController(settings: settings)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        start()
        commands = Command.listen { [weak self] command in self?.perform(command) }
        if showOnLaunch {
            bar.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.unregister()
        bar.saveUsage()
    }

    private func perform(_ command: Command) {
        switch command {
        case .toggle: bar.toggle()
        case .show: bar.show()
        case .hide: bar.hide()
        case .quit: NSApp.terminate(nil)
        case .reloadConfig: reloadConfig()
        case .refreshRates:
            guard settings.currencyFetch else {
                Log.write("refresh-rates ignored: currency is off")
                return
            }
            // An age limit of zero makes any saved rates too old.
            Task.detached { await RateStore.shared.refreshIfStale(everyHours: 0) }
        case .dump, .debugLog: break
        }
    }

    private func reloadConfig() {
        let (fresh, warnings) = Settings.load()
        for warning in warnings {
            Log.write(warning)
        }
        settings = fresh
        bar.apply(settings: fresh)
        start()
        Log.write("config reloaded")
    }

    /// Applies the settings that live outside the bar.
    private func start() {
        let status = hotKeyManager.register(settings.hotKey)
        if status != noErr {
            Log.write("failed to register hotkey (OSStatus \(status))")
        }
        rateRefresh?.cancel()
        rateRefresh =
            settings.currencyFetch
            ? RateStore.shared.startRefreshing(everyHours: settings.currencyRefreshHours) : nil
    }
}
