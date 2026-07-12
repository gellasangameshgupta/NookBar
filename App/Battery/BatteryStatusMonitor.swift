import Combine
import Foundation
import IOKit.ps

protocol BatteryStatusProviding {
    func currentStatus() -> BatteryStatus
}

protocol BatteryStatusChangeObserving: AnyObject {
    func startObservingChanges(_ handler: @escaping () -> Void)
    func stopObservingChanges()
}

struct SystemBatteryStatusProvider: BatteryStatusProviding {
    func currentStatus() -> BatteryStatus {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return .unavailable
        }

        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  description[kIOPSTransportTypeKey] as? String == kIOPSInternalType,
                  description[kIOPSIsPresentKey] as? Bool != false,
                  let currentCapacity = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximumCapacity = description[kIOPSMaxCapacityKey] as? Int,
                  maximumCapacity > 0 else {
                continue
            }

            let percentage = Int((Double(currentCapacity) / Double(maximumCapacity) * 100).rounded())
            return BatteryStatus(
                chargePercentage: min(max(percentage, 0), 100),
                isCharging: description[kIOPSIsChargingKey] as? Bool ?? false
            )
        }

        return .unavailable
    }
}

final class SystemBatteryStatusObserver: BatteryStatusChangeObserving {
    private var runLoopSource: CFRunLoopSource?
    private var changeHandler: (() -> Void)?

    func startObservingChanges(_ handler: @escaping () -> Void) {
        guard runLoopSource == nil else {
            return
        }

        changeHandler = handler

        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else {
                return
            }

            let observer = Unmanaged<SystemBatteryStatusObserver>
                .fromOpaque(context)
                .takeUnretainedValue()
            observer.notifyChange()
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue() else {
            return
        }

        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    func stopObservingChanges() {
        guard let runLoopSource else {
            return
        }

        CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        self.runLoopSource = nil
        changeHandler = nil
    }

    deinit {
        stopObservingChanges()
    }

    private func notifyChange() {
        if Thread.isMainThread {
            changeHandler?()
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.changeHandler?()
            }
        }
    }
}

final class BatteryStatusMonitor: ObservableObject {
    @Published private(set) var status: BatteryStatus

    private let provider: BatteryStatusProviding
    private let changeObserver: BatteryStatusChangeObserving
    private var refreshTimer: Timer?

    init(
        provider: BatteryStatusProviding = SystemBatteryStatusProvider(),
        changeObserver: BatteryStatusChangeObserving = SystemBatteryStatusObserver()
    ) {
        self.provider = provider
        self.changeObserver = changeObserver
        status = provider.currentStatus()
    }

    func start() {
        guard refreshTimer == nil else {
            return
        }

        refresh()
        changeObserver.startObservingChanges { [weak self] in
            self?.refresh()
        }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        changeObserver.stopObservingChanges()
    }

    func refresh() {
        status = provider.currentStatus()
    }

    deinit {
        stop()
    }
}
