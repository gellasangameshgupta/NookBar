import XCTest
@testable import NookBar

final class AppPreferencesTests: XCTestCase {
    func testDefaultsToAllDisplaysAndHoverExpansion() {
        let preferences = AppPreferences(store: InMemoryPreferencesStore())

        XCTAssertEqual(preferences.displaySelection, .allDisplays)
        XCTAssertTrue(preferences.expandsOnHover)
        XCTAssertEqual(preferences.hoverOpenDelay, 0.3)
    }

    func testDisplaySelectionPersistsOnlyTheDisplayIdentifier() {
        let store = InMemoryPreferencesStore()
        let preferences = AppPreferences(store: store)

        preferences.selectDisplay(id: "A1B2-C3D4")

        XCTAssertEqual(store.string(forKey: "displaySelection"), "display:A1B2-C3D4")
        XCTAssertEqual(AppPreferences(store: store).displaySelection, .display(id: "A1B2-C3D4"))
    }

    func testInvalidDisplaySelectionFallsBackToAllDisplays() {
        let store = InMemoryPreferencesStore(strings: ["displaySelection": "Kitchen display"])

        XCTAssertEqual(AppPreferences(store: store).displaySelection, .allDisplays)
    }

    func testHoverExpansionPreferencePersists() {
        let store = InMemoryPreferencesStore()
        let preferences = AppPreferences(store: store)

        preferences.setExpandsOnHover(false)

        XCTAssertFalse(AppPreferences(store: store).expandsOnHover)
    }

    func testHoverDelayPersistsAndStaysWithinTheSupportedRange() {
        let store = InMemoryPreferencesStore()
        let preferences = AppPreferences(store: store)

        preferences.setHoverOpenDelay(0.7)
        XCTAssertEqual(AppPreferences(store: store).hoverOpenDelay, 0.7)

        preferences.setHoverOpenDelay(3)
        XCTAssertEqual(preferences.hoverOpenDelay, 1)
    }
}

final class OverlayViewModelTests: XCTestCase {
    func testAcceptedShelfDragImmediatelyExpandsTheSurface() {
        let viewModel = OverlayViewModel(preferences: AppPreferences(store: InMemoryPreferencesStore()))

        viewModel.updateShelfDropTargeted(true)

        XCTAssertTrue(viewModel.isShelfDropTargeted)
        XCTAssertEqual(viewModel.presentation, .expanded)

        viewModel.updateShelfDropTargeted(false)

        XCTAssertFalse(viewModel.isShelfDropTargeted)
        XCTAssertEqual(viewModel.presentation, .expanded)
    }

    func testShelfActionPublishesCompletionFeedback() {
        let dispatcher = TestShelfItemActionDispatcher(result: .copied)
        let viewModel = OverlayViewModel(
            preferences: AppPreferences(store: InMemoryPreferencesStore()),
            shelfItemActionDispatcher: dispatcher
        )
        let item = ShelfItem(
            id: UUID(),
            kind: .text,
            title: "Meeting notes",
            subtitle: "Text",
            payload: .text("Meeting notes")
        )

        viewModel.performShelfAction(for: item)

        XCTAssertEqual(dispatcher.performedItems, [item])
        XCTAssertEqual(viewModel.shelfActionMessage, "Copied text")
    }
}

private final class InMemoryPreferencesStore: PreferencesStore {
    private var booleans: [String: Bool] = [:]
    private var doubles: [String: Double] = [:]
    private var strings: [String: String]

    init(strings: [String: String] = [:]) {
        self.strings = strings
    }

    func bool(forKey defaultName: String) -> Bool {
        booleans[defaultName] ?? false
    }

    func double(forKey defaultName: String) -> Double {
        doubles[defaultName] ?? 0
    }

    func object(forKey defaultName: String) -> Any? {
        booleans[defaultName] ?? doubles[defaultName] ?? strings[defaultName]
    }

    func string(forKey defaultName: String) -> String? {
        strings[defaultName]
    }

    func set(_ value: Bool, forKey defaultName: String) {
        booleans[defaultName] = value
    }

    func set(_ value: Double, forKey defaultName: String) {
        doubles[defaultName] = value
    }

    func set(_ value: String?, forKey defaultName: String) {
        strings[defaultName] = value
    }
}

private final class TestShelfItemActionDispatcher: ShelfItemActionPerforming {
    let result: ShelfItemActionResult
    private(set) var performedItems: [ShelfItem] = []

    init(result: ShelfItemActionResult) {
        self.result = result
    }

    func performAction(for item: ShelfItem) -> ShelfItemActionResult {
        performedItems.append(item)
        return result
    }
}
