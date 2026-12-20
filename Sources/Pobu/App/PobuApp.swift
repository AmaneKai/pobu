import AppKit

/// Entry point for the Pobu launcher application.
@MainActor
public enum PobuApp {
    /// Launches Pobu and runs the AppKit event loop.
    public static func run(showOnLaunch: Bool) {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.mainMenu = MainMenu.make()

        let delegate = AppDelegate(showOnLaunch: showOnLaunch)
        app.delegate = delegate

        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}
