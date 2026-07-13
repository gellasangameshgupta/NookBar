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

    func testFeatureControlsDefaultToEnabled() {
        let preferences = AppPreferences(store: InMemoryPreferencesStore())

        XCTAssertTrue(preferences.calendarTodayEnabled)
        XCTAssertTrue(preferences.cameraMirrorEnabled)
    }

    func testFeatureControlsPersistIndependently() {
        let store = InMemoryPreferencesStore()
        let preferences = AppPreferences(store: store)

        preferences.setCalendarTodayEnabled(false)
        preferences.setCameraMirrorEnabled(false)

        let restored = AppPreferences(store: store)
        XCTAssertFalse(restored.calendarTodayEnabled)
        XCTAssertFalse(restored.cameraMirrorEnabled)
    }

    func testMusicPreferencesHavePrivacyPreservingDefaults() {
        let preferences = AppPreferences(store: InMemoryPreferencesStore())

        XCTAssertFalse(preferences.musicActivityEnabled)
        XCTAssertEqual(preferences.musicProvider, .appleMusic)
        XCTAssertTrue(preferences.musicLyricsEnabled)
        XCTAssertFalse(preferences.musicVisualizerEnabled)
        XCTAssertTrue(preferences.musicSneakPeekEnabled)
    }

    func testMusicPreferencesPersistIndependently() {
        let store = InMemoryPreferencesStore()
        let preferences = AppPreferences(store: store)

        preferences.setMusicActivityEnabled(true)
        preferences.setMusicProvider(.spotify)
        preferences.setMusicLyricsEnabled(false)
        preferences.setMusicVisualizerEnabled(true)
        preferences.setMusicSneakPeekEnabled(false)

        let restored = AppPreferences(store: store)
        XCTAssertTrue(restored.musicActivityEnabled)
        XCTAssertEqual(restored.musicProvider, .spotify)
        XCTAssertFalse(restored.musicLyricsEnabled)
        XCTAssertTrue(restored.musicVisualizerEnabled)
        XCTAssertFalse(restored.musicSneakPeekEnabled)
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

    func testMirrorRemainsVisibleWhenTheOverlayCollapses() {
        let viewModel = OverlayViewModel(preferences: AppPreferences(store: InMemoryPreferencesStore()))

        viewModel.showMirror()
        viewModel.toggle()
        XCTAssertEqual(viewModel.presentation, .expanded)

        viewModel.collapse()

        XCTAssertEqual(viewModel.presentation, .compact)
        XCTAssertTrue(viewModel.isMirrorVisible)

        viewModel.hideMirror()

        XCTAssertFalse(viewModel.isMirrorVisible)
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
