import AppKit
import SwiftUI

final class OverlayWindowController {
    private var screen: NSScreen
    private let viewModel: OverlayViewModel
    private let hostingView: NSHostingView<NookBarOverlayView>
    private let panel: NookBarPanel

    init(
        screen: NSScreen,
        preferences: AppPreferences,
        batteryMonitor: BatteryStatusMonitor,
        shelfStore: ShelfStore,
        calendarMonitor: CalendarStatusMonitor,
        cameraMonitor: CameraMirrorMonitor,
        musicMonitor: MusicActivityMonitor
    ) {
        let viewModel = OverlayViewModel(preferences: preferences, shelfStore: shelfStore)

        self.screen = screen
        self.viewModel = viewModel
        hostingView = NSHostingView(
            rootView: NookBarOverlayView(
                viewModel: viewModel,
                batteryMonitor: batteryMonitor,
                shelfStore: shelfStore,
                calendarMonitor: calendarMonitor,
                cameraMonitor: cameraMonitor,
                musicMonitor: musicMonitor,
                preferences: preferences
            )
        )
        panel = NookBarPanel(
            contentRect: CGRect(origin: .zero, size: OverlayGeometry.hostSize),
            contentView: hostingView
        )

        hostingView.frame = CGRect(origin: .zero, size: OverlayGeometry.hostSize)
        updateHostGeometry()
    }

    func show() {
        panel.orderFrontRegardless()
    }

    func update(screen: NSScreen) {
        self.screen = screen
        updateHostGeometry()
    }

    func close() {
        panel.orderOut(nil)
    }

    func hideMirror() {
        viewModel.hideMirror()
    }

    private func updateHostGeometry() {
        panel.setFrame(OverlayGeometry.hostFrame(screenFrame: screen.frame), display: true)
    }
}
