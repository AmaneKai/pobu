import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings: Settings
    private let showOnLaunch: Bool
    private let bar: BarController
    private lazy var hotKeyManager = HotKeyManager { [weak self] in
        self?.bar.toggle()
    }

    init(settings: Settings, showOnLaunch: Bool) {
        self.settings = settings
        self.showOnLaunch = showOnLaunch
        self.bar = BarController(settings: settings)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        registerHotKey()
        if settings.currencyFetch {
            RateStore.shared.startRefreshing(everyHours: settings.currencyRefreshHours)
        }
        if showOnLaunch {
            bar.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.unregister()
    }

    private func registerHotKey() {
        let status = hotKeyManager.register(settings.hotKey)
        if status != noErr {
            fputs("pobu: failed to register hotkey (OSStatus \(status))\n", stderr)
        }
    }
}
