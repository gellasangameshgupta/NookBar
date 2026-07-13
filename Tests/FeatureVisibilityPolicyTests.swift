import XCTest
@testable import NookBar

final class FeatureVisibilityPolicyTests: XCTestCase {
    func testEnabledFeaturesRefreshTheirOwnMonitors() {
        XCTAssertEqual(
            FeatureVisibilityPolicy.effects(calendarTodayEnabled: true, cameraMirrorEnabled: true),
            [.refreshCalendar, .refreshCamera]
        )
    }

    func testDisabledFeaturesClearCalendarAndStopCameraMirror() {
        XCTAssertEqual(
            FeatureVisibilityPolicy.effects(calendarTodayEnabled: false, cameraMirrorEnabled: false),
            [.clearCalendar, .stopCameraMirror]
        )
    }
}
