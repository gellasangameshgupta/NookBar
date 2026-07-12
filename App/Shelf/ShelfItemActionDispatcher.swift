import AppKit
import Foundation

protocol ShelfItemActionPerforming {
    func performAction(for item: ShelfItem, completion: @escaping (ShelfItemActionResult) -> Void)
}

enum ShelfItemActionResult: Equatable {
    case opened
    case copied
    case unavailable
    case failed
}

protocol ShelfItemActionHandling {
    func open(_ url: URL, completion: @escaping (Bool) -> Void)
    func copy(_ text: String) -> Bool
}

final class ShelfItemActionDispatcher: ShelfItemActionPerforming {
    private let handler: ShelfItemActionHandling

    init(handler: ShelfItemActionHandling = SystemShelfItemActionHandler()) {
        self.handler = handler
    }

    func performAction(for item: ShelfItem, completion: @escaping (ShelfItemActionResult) -> Void) {
        switch item.payload {
        case let .file(url):
            guard let url else {
                completion(.unavailable)
                return
            }

            let hasSecurityScope = url.startAccessingSecurityScopedResource()
            handler.open(url) { opened in
                if hasSecurityScope {
                    url.stopAccessingSecurityScopedResource()
                }
                completion(opened ? .opened : .failed)
            }
        case let .link(url):
            handler.open(url) { opened in
                completion(opened ? .opened : .failed)
            }
        case let .text(text):
            completion(handler.copy(text) ? .copied : .failed)
        }
    }
}

private final class SystemShelfItemActionHandler: ShelfItemActionHandling {
    func open(_ url: URL, completion: @escaping (Bool) -> Void) {
        guard let applicationURL = NSWorkspace.shared.urlForApplication(toOpen: url) else {
            completion(false)
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.open([url], withApplicationAt: applicationURL, configuration: configuration) { application, error in
            completion(application != nil && error == nil)
        }
    }

    func copy(_ text: String) -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }
}
