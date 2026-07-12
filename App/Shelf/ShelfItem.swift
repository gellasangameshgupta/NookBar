import Foundation

enum ShelfItemKind: Equatable {
    case file
    case link
    case text

    var symbolName: String {
        switch self {
        case .file:
            "doc"
        case .link:
            "link"
        case .text:
            "text.alignleft"
        }
    }

    var label: String {
        switch self {
        case .file:
            "File"
        case .link:
            "Link"
        case .text:
            "Text"
        }
    }

    var actionLabel: String {
        switch self {
        case .file:
            "Open file"
        case .link:
            "Open link"
        case .text:
            "Copy text"
        }
    }
}

enum ShelfItemPayload: Equatable {
    case file(URL?)
    case link(URL)
    case text(String)
}

struct ShelfItem: Identifiable, Equatable {
    let id: UUID
    let kind: ShelfItemKind
    let title: String
    let subtitle: String
    let payload: ShelfItemPayload
    let fileBookmarkData: Data?

    var isAvailable: Bool {
        if case let .file(url) = payload {
            return url != nil
        }

        return true
    }
}
