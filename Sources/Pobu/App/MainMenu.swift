import AppKit

/// The app has no visible menu bar, but the text field needs these items for their shortcuts.
@MainActor
enum MainMenu {
    static func make() -> NSMenu {
        let editMenu = NSMenu(title: "Edit")
        let items: [(title: String, action: Selector, key: String)] = [
            ("Cut", #selector(NSText.cut(_:)), "x"),
            ("Copy", #selector(NSText.copy(_:)), "c"),
            ("Paste", #selector(NSText.paste(_:)), "v"),
            ("Select All", #selector(NSText.selectAll(_:)), "a"),
        ]
        for item in items {
            editMenu.addItem(withTitle: item.title, action: item.action, keyEquivalent: item.key)
        }

        let editItem = NSMenuItem()
        editItem.submenu = editMenu
        let mainMenu = NSMenu()
        mainMenu.addItem(editItem)
        return mainMenu
    }
}
