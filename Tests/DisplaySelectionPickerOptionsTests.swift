import XCTest
@testable import NookBar

final class DisplaySelectionPickerOptionsTests: XCTestCase {
    func testOptionsUseDisplayNamesOnlyForPresentation() {
        let options = DisplaySelectionPickerOptions.make(
            availableDisplays: [
                DisplayOption(identifier: "A1B2-C3D4", name: "Studio Display"),
                DisplayOption(identifier: "E5F6-G7H8", name: "Projector")
            ],
            selected: .allDisplays
        )

        XCTAssertEqual(options.map(\.title), ["All displays", "Studio Display", "Projector"])
        XCTAssertEqual(options.map(\.selection), [
            .allDisplays,
            .display(id: "A1B2-C3D4"),
            .display(id: "E5F6-G7H8")
        ])
    }

    func testUnavailableSelectedDisplayRemainsSelectableByItsIdentifier() {
        let options = DisplaySelectionPickerOptions.make(
            availableDisplays: [DisplayOption(identifier: "active", name: "Built-in Display")],
            selected: .display(id: "missing-display")
        )

        XCTAssertEqual(options.last?.selection, .display(id: "missing-display"))
        XCTAssertEqual(options.last?.title, "Unavailable display (missing-)")
    }
}
