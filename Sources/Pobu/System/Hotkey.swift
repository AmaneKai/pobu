import AppKit
import Carbon

enum Modifier: String, CaseIterable, Hashable, Sendable {
    case command = "cmd"
    case option = "opt"
    case control = "ctrl"
    case shift = "shift"

    var carbonBit: UInt32 {
        switch self {
        case .command: UInt32(cmdKey)
        case .option: UInt32(optionKey)
        case .control: UInt32(controlKey)
        case .shift: UInt32(shiftKey)
        }
    }

    var cocoaFlag: NSEvent.ModifierFlags {
        switch self {
        case .command: .command
        case .option: .option
        case .control: .control
        case .shift: .shift
        }
    }
}

struct HotKey: Equatable, Sendable {
    let keyCode: UInt32
    let modifiers: UInt32

    static let defaultToggle = HotKey(
        keyCode: UInt32(kVK_Space),
        modifiers: UInt32(cmdKey)
    )

    var cocoaModifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(
            Modifier.allCases.filter { modifiers & $0.carbonBit != 0 }.map(\.cocoaFlag)
        )
    }
}

@MainActor
final class HotKeyManager {
    private static let signature: OSType = 0x504F_4255  // "POBU" wtf is this
    private static let hotKeyID: UInt32 = 1

    private var handlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private var onPress: @MainActor () -> Void

    init(onPress: @escaping @MainActor () -> Void) {
        self.onPress = onPress
    }

    static func isSystemReserved(_ hotKey: HotKey) -> Bool {
        var rawHotKeys: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&rawHotKeys) == noErr,
            let entries = rawHotKeys?.takeRetainedValue() as? [[String: Any]]
        else {
            return false
        }

        let mask: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
        for entry in entries {
            guard let enabled = entry["kHISymbolicHotKeyEnabled"] as? Bool, enabled,
                let code = entry["kHISymbolicHotKeyCode"] as? Int,
                let rawMods = entry["kHISymbolicHotKeyModifiers"] as? UInt
            else {
                continue
            }
            let mods = NSEvent.ModifierFlags(rawValue: rawMods).intersection(mask)
            if code == Int(hotKey.keyCode) && mods == hotKey.cocoaModifiers {
                return true
            }
        }
        return false
    }

    @discardableResult
    func register(_ hotKey: HotKey) -> OSStatus {
        unregister()

        if Self.isSystemReserved(hotKey) {
            fputs(
                "pobu: warning: hotkey is reserved by macOS (e.g. Spotlight). \n"
                    + " Disable Spotlight's shortcut in System Settings > Keyboard > "
                    + "Keyboard Shortcuts > Spotlight.\n",
                stderr
            )
        }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return OSStatus(eventNotHandledErr) }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated {
                manager.onPress()
            }
            return noErr
        }

        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        guard installStatus == noErr else { return installStatus }

        let id = EventHotKeyID(signature: Self.signature, id: Self.hotKeyID)
        let status = RegisterEventHotKey(
            hotKey.keyCode,
            hotKey.modifiers,
            id,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if status != noErr {
            unregister()
        }
        return status
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }
}
