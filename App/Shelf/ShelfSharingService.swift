import AppKit
import Foundation

protocol ShelfSharing {
    func share(_ item: ShelfItem) -> Bool
}

final class SystemShelfSharingService: NSObject, ShelfSharing, NSSharingServicePickerDelegate, NSSharingServiceDelegate {
    private var activeSessions: [ShareSession] = []

    func share(_ item: ShelfItem) -> Bool {
        let sharedItem: Any
        let scopedURL: URL?

        switch item.payload {
        case let .file(url):
            guard let url else { return false }
            sharedItem = url
            scopedURL = url.startAccessingSecurityScopedResource() ? url : nil
        case let .link(url):
            sharedItem = url
            scopedURL = nil
        case let .text(text):
            sharedItem = text
            scopedURL = nil
        }

        guard let view = NSApp.windows.first(where: { $0.isVisible })?.contentView else {
            scopedURL?.stopAccessingSecurityScopedResource()
            return false
        }

        let session = ShareSession(scopedURL: scopedURL) { [weak self] finished in
            self?.activeSessions.removeAll { $0 === finished }
        }
        let picker = NSSharingServicePicker(items: [sharedItem])
        picker.delegate = self
        session.picker = picker
        activeSessions.append(session)
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .maxY)
        return true
    }

    func sharingServicePicker(_ sharingServicePicker: NSSharingServicePicker, sharingServicesForItems items: [Any], proposedSharingServices proposedServices: [NSSharingService]) -> [NSSharingService] {
        guard let session = activeSessions.first(where: { $0.picker === sharingServicePicker }) else {
            return proposedServices
        }
        proposedServices.forEach { $0.delegate = session }
        return proposedServices
    }
}

private final class ShareSession: NSObject, NSSharingServiceDelegate {
    weak var picker: NSSharingServicePicker?
    private let scopedURL: URL?
    private let finish: (ShareSession) -> Void

    init(scopedURL: URL?, finish: @escaping (ShareSession) -> Void) {
        self.scopedURL = scopedURL
        self.finish = finish
    }

    func sharingService(_ sharingService: NSSharingService, didShareItems items: [Any]) {
        complete()
    }

    func sharingService(_ sharingService: NSSharingService, didFailToShareItems items: [Any], error: Error) {
        complete()
    }

    private func complete() {
        scopedURL?.stopAccessingSecurityScopedResource()
        finish(self)
    }
}
