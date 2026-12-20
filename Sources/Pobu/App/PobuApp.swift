import AppKit

/// Entry point for the Pobu launcher application.
@MainActor
public enum PobuApp {
    /// Sends a command to the running copy, or with none, becomes the running copy.
    /// Returns the exit status.
    public static func main(arguments: [String]) -> Int32 {
        if let first = arguments.first, first != "--show" {
            guard let command = Command(rawValue: first), arguments.count == 1 else {
                fputs("\(Command.usage)\n", stderr)
                return 2
            }
            return command.run()
        }
        run(showOnLaunch: arguments.contains("--show"))
        return 0
    }

    /// Launches Pobu and runs the AppKit event loop.
    private static func run(showOnLaunch: Bool) {
        guard let lock = InstanceLock() else {
            Log.write("already running")
            return
        }
        let (settings, warnings) = Settings.load()
        for warning in warnings {
            Log.write(warning)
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
