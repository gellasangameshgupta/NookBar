import Foundation

struct BatteryStatus: Equatable {
    let chargePercentage: Int?
    let isCharging: Bool

    static let unavailable = Self(chargePercentage: nil, isCharging: false)

    var isAvailable: Bool {
        chargePercentage != nil
    }

    var compactLabel: String {
        guard let chargePercentage else {
            return "NookBar"
        }

        return "\(chargePercentage)%"
    }

    var detailLabel: String {
        guard let chargePercentage else {
            return "Power details unavailable"
        }

        return isCharging ? "Charging at \(chargePercentage)%" : "Battery at \(chargePercentage)%"
    }

    var symbolName: String {
        guard let chargePercentage else {
            return "battery.slash"
        }

        let level = isCharging ? 100 : chargePercentage
        return switch level {
        case 0 ... 12:
            "battery.0percent"
        case 13 ... 37:
            "battery.25percent"
        case 38 ... 62:
            "battery.50percent"
        case 63 ... 87:
            "battery.75percent"
        default:
            isCharging ? "battery.100percent.bolt" : "battery.100percent"
        }
    }
}
