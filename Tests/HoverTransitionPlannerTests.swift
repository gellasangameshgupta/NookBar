import XCTest
@testable import NookBar

final class HoverTransitionPlannerTests: XCTestCase {
    func testEnabledPointerEntrySchedulesTheConfiguredExpansionDelay() {
        XCTAssertEqual(
            HoverTransitionPlanner.transition(isInside: true, isExpansionEnabled: true, expansionDelay: 0.3),
            .expand(after: 0.3)
        )
    }

    func testPointerExitSchedulesTheReferenceCollapseDelay() {
        XCTAssertEqual(
            HoverTransitionPlanner.transition(isInside: false, isExpansionEnabled: true),
            .collapse(after: 0.1)
        )
    }

    func testDisabledPointerEntrySchedulesNothingButExitCanStillCloseAClickOpenedSurface() {
        XCTAssertEqual(
            HoverTransitionPlanner.transition(isInside: true, isExpansionEnabled: false),
            .none
        )
        XCTAssertEqual(
            HoverTransitionPlanner.transition(isInside: false, isExpansionEnabled: false),
            .collapse(after: 0.1)
        )
    }

    func testExpansionDelayIsConstrainedToTheSettingsRange() {
        XCTAssertEqual(
            HoverTransitionPlanner.transition(isInside: true, isExpansionEnabled: true, expansionDelay: 4),
            .expand(after: 1)
        )
    }
}
