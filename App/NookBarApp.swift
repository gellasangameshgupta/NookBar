import SwiftUI

@main
struct NookBarApp: App {
    @NSApplicationDelegateAdaptor(NookBarAppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("NookBar", systemImage: "rectangle.topthird.inset.filled") {
            NookBarMenu()
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(preferences: appDelegate.preferences)
        }
    }
}
