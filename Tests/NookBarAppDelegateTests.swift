import AppKit
import XCTest
@testable import NookBar

final class NookBarAppDelegateTests: XCTestCase {
    func testAppRemainsRunningWhenItsLastWindowCloses() {
        let appDelegate = NookBarAppDelegate()

        XCTAssertFalse(appDelegate.applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared))
    }

    func testAppDoesNotRestorePreviousWindowsAtLaunch() {
        let appDelegate = NookBarAppDelegate()

        XCTAssertFalse(appDelegate.applicationShouldRestoreState(NSApplication.shared))
    }
}
