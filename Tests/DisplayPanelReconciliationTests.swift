import XCTest
@testable import NookBar

final class DisplayPanelReconciliationTests: XCTestCase {
    func testPlanCreatesOnlyNewDisplayPanels() {
        let plan = DisplayPanelReconciliation.plan(
            existingIdentifiers: ["primary"],
            targetIdentifiers: ["primary", "external"]
        )

        XCTAssertEqual(plan.identifiersToCreate, ["external"])
        XCTAssertEqual(plan.identifiersToRemove, [])
        XCTAssertEqual(plan.identifiersToUpdate, ["primary"])
    }

    func testPlanRemovesDisconnectedDisplaysAndKeepsStableUUIDPanels() {
        let plan = DisplayPanelReconciliation.plan(
            existingIdentifiers: ["primary", "removed"],
            targetIdentifiers: ["primary", "new"]
        )

        XCTAssertEqual(plan.identifiersToRemove, ["removed"])
        XCTAssertEqual(plan.identifiersToCreate, ["new"])
        XCTAssertEqual(plan.identifiersToUpdate, ["primary"])
    }

    func testPlanRemovesAllPanelsWhenNoTargetDisplayIsAvailable() {
        let plan = DisplayPanelReconciliation.plan(
            existingIdentifiers: ["primary", "external"],
            targetIdentifiers: []
        )

        XCTAssertEqual(plan.identifiersToRemove, ["primary", "external"])
        XCTAssertTrue(plan.identifiersToCreate.isEmpty)
        XCTAssertTrue(plan.identifiersToUpdate.isEmpty)
    }
}
