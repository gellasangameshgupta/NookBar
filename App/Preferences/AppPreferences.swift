import Combine
import Foundation

protocol PreferencesStore: AnyObject {
    func bool(forKey defaultName: String) -> Bool
    func double(forKey defaultName: String) -> Double
    func object(forKey defaultName: String) -> Any?
    func string(forKey defaultName: String) -> String?
    func set(_ value: Bool, forKey defaultName: String)
    func set(_ value: Double, forKey defaultName: String)
    func set(_ value: String?, forKey defaultName: String)
}

final class UserDefaultsPreferencesStore: PreferencesStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func bool(forKey defaultName: String) -> Bool {
        defaults.bool(forKey: defaultName)
    }

    func double(forKey defaultName: String) -> Double {
        defaults.double(forKey: defaultName)
    }

    func object(forKey defaultName: String) -> Any? {
        defaults.object(forKey: defaultName)
    }

    func string(forKey defaultName: String) -> String? {
        defaults.string(forKey: defaultName)
    }

    func set(_ value: Bool, forKey defaultName: String) {
        defaults.set(value, forKey: defaultName)
    }

    func set(_ value: Double, forKey defaultName: String) {
        defaults.set(value, forKey: defaultName)
    }

    func set(_ value: String?, forKey defaultName: String) {
        defaults.set(value, forKey: defaultName)
    }
}

final class AppPreferences: ObservableObject {
    @Published private(set) var displaySelection: DisplaySelection
    @Published private(set) var expandsOnHover: Bool
    @Published private(set) var hoverOpenDelay: TimeInterval
    @Published private(set) var calendarTodayEnabled: Bool
    @Published private(set) var cameraMirrorEnabled: Bool
    @Published private(set) var musicActivityEnabled: Bool
    @Published private(set) var musicProvider: MusicProviderKind
    @Published private(set) var musicLyricsEnabled: Bool
    @Published private(set) var musicVisualizerEnabled: Bool
    @Published private(set) var musicSneakPeekEnabled: Bool

    private let store: PreferencesStore

    init(store: PreferencesStore = UserDefaultsPreferencesStore()) {
        self.store = store
        displaySelection = DisplaySelection(storageValue: store.string(forKey: Keys.displaySelection))
        expandsOnHover = store.object(forKey: Keys.expandsOnHover) != nil ? store.bool(forKey: Keys.expandsOnHover) : true
        hoverOpenDelay = Self.validHoverOpenDelay(
            store.object(forKey: Keys.hoverOpenDelay) != nil
                ? store.double(forKey: Keys.hoverOpenDelay)
                : HoverTransitionPlanner.defaultExpansionDelay
        )
        calendarTodayEnabled = store.object(forKey: Keys.calendarTodayEnabled) != nil
            ? store.bool(forKey: Keys.calendarTodayEnabled)
            : true
        cameraMirrorEnabled = store.object(forKey: Keys.cameraMirrorEnabled) != nil
            ? store.bool(forKey: Keys.cameraMirrorEnabled)
            : true
        musicActivityEnabled = store.object(forKey: Keys.musicActivityEnabled) != nil
            ? store.bool(forKey: Keys.musicActivityEnabled)
            : false
        musicProvider = MusicProviderKind(storageValue: store.string(forKey: Keys.musicProvider))
        musicLyricsEnabled = store.object(forKey: Keys.musicLyricsEnabled) != nil
            ? store.bool(forKey: Keys.musicLyricsEnabled)
            : true
        musicVisualizerEnabled = store.object(forKey: Keys.musicVisualizerEnabled) != nil
            ? store.bool(forKey: Keys.musicVisualizerEnabled)
            : false
        musicSneakPeekEnabled = store.object(forKey: Keys.musicSneakPeekEnabled) != nil
            ? store.bool(forKey: Keys.musicSneakPeekEnabled)
            : true
    }

    func selectAllDisplays() {
        updateDisplaySelection(.allDisplays)
    }

    func selectDisplay(id: String) {
        updateDisplaySelection(.display(id: id))
    }

    func setDisplaySelection(_ selection: DisplaySelection) {
        updateDisplaySelection(selection)
    }

    func setExpandsOnHover(_ value: Bool) {
        expandsOnHover = value
        store.set(value, forKey: Keys.expandsOnHover)
    }

    func setHoverOpenDelay(_ value: TimeInterval) {
        let validValue = Self.validHoverOpenDelay(value)
        hoverOpenDelay = validValue
        store.set(validValue, forKey: Keys.hoverOpenDelay)
    }

    func setCalendarTodayEnabled(_ value: Bool) {
        calendarTodayEnabled = value
        store.set(value, forKey: Keys.calendarTodayEnabled)
    }

    func setCameraMirrorEnabled(_ value: Bool) {
        cameraMirrorEnabled = value
        store.set(value, forKey: Keys.cameraMirrorEnabled)
    }

    func setMusicActivityEnabled(_ value: Bool) {
        musicActivityEnabled = value
        store.set(value, forKey: Keys.musicActivityEnabled)
    }

    func setMusicProvider(_ value: MusicProviderKind) {
        musicProvider = value
        store.set(value.storageValue, forKey: Keys.musicProvider)
    }

    func setMusicLyricsEnabled(_ value: Bool) {
        musicLyricsEnabled = value
        store.set(value, forKey: Keys.musicLyricsEnabled)
    }

    func setMusicVisualizerEnabled(_ value: Bool) {
        musicVisualizerEnabled = value
        store.set(value, forKey: Keys.musicVisualizerEnabled)
    }

    func setMusicSneakPeekEnabled(_ value: Bool) {
        musicSneakPeekEnabled = value
        store.set(value, forKey: Keys.musicSneakPeekEnabled)
    }

    private func updateDisplaySelection(_ selection: DisplaySelection) {
        displaySelection = selection
        store.set(selection.storageValue, forKey: Keys.displaySelection)
    }

    private static func validHoverOpenDelay(_ value: TimeInterval) -> TimeInterval {
        min(max(value, 0), 1)
    }
}

private enum Keys {
    static let displaySelection = "displaySelection"
    static let expandsOnHover = "expandsOnHover"
    static let hoverOpenDelay = "hoverOpenDelay"
    static let calendarTodayEnabled = "calendarTodayEnabled"
    static let cameraMirrorEnabled = "cameraMirrorEnabled"
    static let musicActivityEnabled = "musicActivityEnabled"
    static let musicProvider = "musicProvider"
    static let musicLyricsEnabled = "musicLyricsEnabled"
    static let musicVisualizerEnabled = "musicVisualizerEnabled"
    static let musicSneakPeekEnabled = "musicSneakPeekEnabled"
}
