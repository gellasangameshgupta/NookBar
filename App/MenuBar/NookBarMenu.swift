import AppKit
import SwiftUI

struct NookBarMenu: View {
    var body: some View {
        Text("NookBar")
        Text("A calm space at the top of your screen.")

        Divider()

        SettingsLink {
            Text("Settings…")
        }

        Divider()

        Button("Quit NookBar") {
            NSApplication.shared.terminate(nil)
        }
    }
}
