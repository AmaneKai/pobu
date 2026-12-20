import AppKit

/// Entry point for the Pobu launcher application.
@MainActor
public enum PobuApp {
    /// Launches Pobu and runs the AppKit event loop.
    public static func run(showOnLaunch: Bool) {
        guard let lock = InstanceLock() else {
            fputs("pobu: already running\n", stderr)
            return
        }
        let (settings, warnings) = Settings.load()
        for warning in warnings {
            fputs("pobu: \(warning)\n", stderr)
        }

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.mainMenu = MainMenu.make()

        let delegate = AppDelegate(settings: settings, showOnLaunch: showOnLaunch)
        app.delegate = delegate

        withExtendedLifetime((delegate, lock)) {
            app.run()
        }
    }
}
