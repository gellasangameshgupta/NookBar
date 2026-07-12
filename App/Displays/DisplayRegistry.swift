import AppKit
import CoreGraphics

struct DisplayTarget {
    let identifier: String
    let screen: NSScreen
}

enum DisplayRegistry {
    static func availableDisplays() -> [DisplayTarget] {
        NSScreen.screens.compactMap { screen in
            guard let identifier = stableIdentifier(for: screen) else {
                return nil
            }

            return DisplayTarget(identifier: identifier, screen: screen)
        }
    }

    static func availableDisplayOptions() -> [DisplayOption] {
        availableDisplays().map {
            DisplayOption(identifier: $0.identifier, name: $0.screen.localizedName)
        }
    }

    static func stableIdentifier(for screen: NSScreen) -> String? {
        guard let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }

        let displayID = CGDirectDisplayID(screenNumber.uint32Value)
        guard let displayUUID = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
            return nil
        }

        return CFUUIDCreateString(nil, displayUUID) as String
    }
}
