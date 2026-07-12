import XCTest
@testable import NookBar

final class BatteryStatusTests: XCTestCase {
    func testChargingStatusUsesTheChargingSymbolAndCopy() {
        let status = BatteryStatus(chargePercentage: 63, isCharging: true)

        XCTAssertEqual(status.compactLabel, "63%")
        XCTAssertEqual(status.detailLabel, "Charging at 63%")
        XCTAssertEqual(status.symbolName, "battery.100percent.bolt")
    }

    func testUnavailableStatusUsesAnExplicitFallback() {
        XCTAssertFalse(BatteryStatus.unavailable.isAvailable)
        XCTAssertEqual(BatteryStatus.unavailable.detailLabel, "Power details unavailable")
        XCTAssertEqual(BatteryStatus.unavailable.symbolName, "battery.slash")
    }

    func testMonitorRefreshesFromItsInjectedProvider() {
        let provider = TestBatteryProvider(status: BatteryStatus(chargePercentage: 28, isCharging: false))
        let monitor = BatteryStatusMonitor(provider: provider)

        XCTAssertEqual(monitor.status.chargePercentage, 28)

        provider.status = BatteryStatus(chargePercentage: 64, isCharging: true)
        monitor.refresh()

        XCTAssertEqual(monitor.status, BatteryStatus(chargePercentage: 64, isCharging: true))
    }

    func testMonitorRefreshesImmediatelyWhenPowerSourceObserverSignalsAChange() {
        let provider = TestBatteryProvider(status: BatteryStatus(chargePercentage: 28, isCharging: false))
        let observer = TestBatteryStatusChangeObserver()
        let monitor = BatteryStatusMonitor(provider: provider, changeObserver: observer)

        monitor.start()
        provider.status = BatteryStatus(chargePercentage: 28, isCharging: true)
        observer.signalChange()

        XCTAssertEqual(monitor.status, BatteryStatus(chargePercentage: 28, isCharging: true))
        monitor.stop()
    }

    func testMonitorStopsRespondingToPowerSourceChanges() {
        let provider = TestBatteryProvider(status: BatteryStatus(chargePercentage: 28, isCharging: false))
        let observer = TestBatteryStatusChangeObserver()
        let monitor = BatteryStatusMonitor(provider: provider, changeObserver: observer)

        monitor.start()
        monitor.stop()
        provider.status = BatteryStatus(chargePercentage: 28, isCharging: true)
        observer.signalChange()

        XCTAssertEqual(monitor.status, BatteryStatus(chargePercentage: 28, isCharging: false))
    }
}

private final class TestBatteryProvider: BatteryStatusProviding {
    var status: BatteryStatus

    init(status: BatteryStatus) {
        self.status = status
    }

    func currentStatus() -> BatteryStatus {
        status
    }
}

private final class TestBatteryStatusChangeObserver: BatteryStatusChangeObserving {
    private var changeHandler: (() -> Void)?

    func startObservingChanges(_ handler: @escaping () -> Void) {
        changeHandler = handler
    }

    func stopObservingChanges() {
        changeHandler = nil
    }

    func signalChange() {
        changeHandler?()
    }
}
