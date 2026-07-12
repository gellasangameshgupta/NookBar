import Foundation

enum DisplaySelection: Equatable, Hashable, Sendable {
    case allDisplays
    case display(id: String)

    init(storageValue: String?) {
        guard let storageValue else {
            self = .allDisplays
            return
        }

        if storageValue == Self.allDisplaysStorageValue {
            self = .allDisplays
        } else if storageValue.hasPrefix(Self.displayPrefix) {
            let identifier = String(storageValue.dropFirst(Self.displayPrefix.count))
            self = identifier.isEmpty ? .allDisplays : .display(id: identifier)
        } else {
            self = .allDisplays
        }
    }

    var storageValue: String {
        switch self {
        case .allDisplays:
            Self.allDisplaysStorageValue
        case let .display(id):
            Self.displayPrefix + id
        }
    }

    private static let allDisplaysStorageValue = "all-displays"
    private static let displayPrefix = "display:"
}
