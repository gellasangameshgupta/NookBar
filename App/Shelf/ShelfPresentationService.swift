import AppKit
import Foundation
import Quartz
import UniformTypeIdentifiers

protocol ShelfQuickLooking {
    func preview(_ url: URL) -> Bool
}

protocol ShelfItemDragging {
    func itemProvider(for item: ShelfItem) -> NSItemProvider
}

final class SystemShelfQuickLookController: NSObject, ShelfQuickLooking, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    private var previewURL: URL?
    private var securityScopedURL: URL?

    func preview(_ url: URL) -> Bool {
        let panel = QLPreviewPanel.shared()
        previewURL = url
        securityScopedURL = url.startAccessingSecurityScopedResource() ? url : nil
        panel?.dataSource = self
        panel?.delegate = self
        panel?.reloadData()
        panel?.makeKeyAndOrderFront(nil)
        return panel != nil
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        previewURL == nil ? 0 : 1
    }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        previewURL.map { $0 as NSURL as QLPreviewItem }
    }

    func previewPanelWillClose(_ panel: QLPreviewPanel!) {
        securityScopedURL?.stopAccessingSecurityScopedResource()
        securityScopedURL = nil
        previewURL = nil
    }
}

final class ShelfDragItemProvider: ShelfItemDragging {
    func itemProvider(for item: ShelfItem) -> NSItemProvider {
        switch item.payload {
        case let .file(url):
            guard let url else {
                return NSItemProvider()
            }

            let provider = NSItemProvider()
            provider.registerFileRepresentation(forTypeIdentifier: UTType.fileURL.identifier, fileOptions: [], visibility: .all) { completion in
                let hasSecurityScope = url.startAccessingSecurityScopedResource()
                completion(url, true, nil)
                if hasSecurityScope {
                    url.stopAccessingSecurityScopedResource()
                }
                return nil
            }
            return provider
        case let .link(url):
            return NSItemProvider(object: url as NSURL)
        case let .text(text):
            return NSItemProvider(object: text as NSString)
        }
    }
}
