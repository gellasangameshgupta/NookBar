import AppKit

final class NookBarAppDelegate: NSObject, NSApplicationDelegate {
    let preferences = AppPreferences()
    private var overlayCoordinator: OverlayCoordinator?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let overlayCoordinator = OverlayCoordinator(preferences: preferences)
        self.overlayCoordinator = overlayCoordinator
        overlayCoordinator.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        overlayCoordinator?.stop()
    }

    func applicationShouldRestoreState(_ app: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
