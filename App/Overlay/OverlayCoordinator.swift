import AppKit
import Combine

final class OverlayCoordinator {
    private let batteryMonitor: BatteryStatusMonitor
    private let preferences: AppPreferences
    private let shelfStore: ShelfStore
    private let calendarMonitor: CalendarStatusMonitor
    private let cameraMonitor: CameraMirrorMonitor
    private var controllers: [String: OverlayWindowController] = [:]
    private var displaySelectionObserver: AnyCancellable?
    private var featureVisibilityObserver: AnyCancellable?
    private var screenObserver: NSObjectProtocol?
    private var scheduledReload: DispatchWorkItem?

    init(
        preferences: AppPreferences,
        batteryMonitor: BatteryStatusMonitor = BatteryStatusMonitor(),
        shelfStore: ShelfStore = ShelfStore(),
        calendarMonitor: CalendarStatusMonitor = CalendarStatusMonitor(),
        cameraMonitor: CameraMirrorMonitor = CameraMirrorMonitor()
    ) {
        self.preferences = preferences
        self.batteryMonitor = batteryMonitor
        self.shelfStore = shelfStore
        self.calendarMonitor = calendarMonitor
        self.cameraMonitor = cameraMonitor
    }

    func start() {
        batteryMonitor.start()
        applyFeatureVisibility()
        observeDisplaySelectionIfNeeded()
        observeFeatureVisibilityIfNeeded()

        guard screenObserver == nil else {
            reloadPanels()
            return
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.schedulePanelReload()
        }

        reloadPanels()
    }

    func stop() {
        batteryMonitor.stop()
        cameraMonitor.stopMirror()
        scheduledReload?.cancel()
        scheduledReload = nil
        displaySelectionObserver?.cancel()
        displaySelectionObserver = nil
        featureVisibilityObserver?.cancel()
        featureVisibilityObserver = nil

        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        screenObserver = nil

        controllers.values.forEach { $0.close() }
        controllers.removeAll()
    }

    private func reloadPanels() {
        let targets = selectedTargets()
        let targetIdentifiers = Set(targets.map(\.identifier))
        let reconciliation = DisplayPanelReconciliation.plan(
            existingIdentifiers: Set(controllers.keys),
            targetIdentifiers: targetIdentifiers
        )

        for identifier in reconciliation.identifiersToRemove {
            controllers.removeValue(forKey: identifier)?.close()
        }

        for target in targets {
            if reconciliation.identifiersToUpdate.contains(target.identifier), let controller = controllers[target.identifier] {
                controller.update(screen: target.screen)
            } else {
                let controller = OverlayWindowController(
                    screen: target.screen,
                    preferences: preferences,
                    batteryMonitor: batteryMonitor,
                    shelfStore: shelfStore,
                    calendarMonitor: calendarMonitor,
                    cameraMonitor: cameraMonitor
                )
                controllers[target.identifier] = controller
                controller.show()
            }
        }
    }

    private func schedulePanelReload() {
        scheduledReload?.cancel()

        let reload = DispatchWorkItem { [weak self] in
            self?.reloadPanels()
        }
        scheduledReload = reload
        DispatchQueue.main.async(execute: reload)
    }

    private func observeDisplaySelectionIfNeeded() {
        guard displaySelectionObserver == nil else {
            return
        }

        displaySelectionObserver = preferences.$displaySelection
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reloadPanels()
            }
    }

    private func observeFeatureVisibilityIfNeeded() {
        guard featureVisibilityObserver == nil else {
            return
        }

        featureVisibilityObserver = preferences.$calendarTodayEnabled
            .combineLatest(preferences.$cameraMirrorEnabled)
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.applyFeatureVisibility()
            }
    }

    private func applyFeatureVisibility() {
        for effect in FeatureVisibilityPolicy.effects(
            calendarTodayEnabled: preferences.calendarTodayEnabled,
            cameraMirrorEnabled: preferences.cameraMirrorEnabled
        ) {
            switch effect {
            case .refreshCalendar:
                calendarMonitor.setEnabled(true)
                calendarMonitor.refresh()
            case .clearCalendar:
                calendarMonitor.setEnabled(false)
            case .refreshCamera:
                cameraMonitor.refresh()
            case .stopCameraMirror:
                cameraMonitor.stopMirror()
                controllers.values.forEach { $0.hideMirror() }
            }
        }
    }

    private func selectedTargets() -> [DisplayTarget] {
        let displays = DisplayRegistry.availableDisplays()

        return switch preferences.displaySelection {
        case .allDisplays:
            displays
        case let .display(id):
            displays.filter { $0.identifier == id }
        }
    }
}
