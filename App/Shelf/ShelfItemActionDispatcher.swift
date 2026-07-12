import AppKit
import Foundation

protocol ShelfItemActionPerforming {
    func performAction(for item: ShelfItem) -> ShelfItemActionResult
}

enum ShelfItemActionResult: Equatable {
    case opened
    case copied
    case failed
}

protocol ShelfItemActionHandling {
    func open(_ url: URL) -> Bool
    func copy(_ text: String) -> Bool
}

final class ShelfItemActionDispatcher: ShelfItemActionPerforming {
    private let handler: ShelfItemActionHandling

    init(handler: ShelfItemActionHandling = SystemShelfItemActionHandler()) {
        self.handler = handler
    }

    func performAction(for item: ShelfItem) -> ShelfItemActionResult {
        switch item.payload {
        case let .file(url), let .link(url):
            return handler.open(url) ? .opened : .failed
        case let .text(text):
            return handler.copy(text) ? .copied : .failed
        }
    }
}

private final class SystemShelfItemActionHandler: ShelfItemActionHandling {
    func open(_ url: URL) -> Bool {
        NSWorkspace.shared.open(url)
    }

    func copy(_ text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }
}
