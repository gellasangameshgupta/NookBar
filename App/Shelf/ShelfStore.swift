import Combine
import Foundation

final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem]
    @Published private(set) var actionMessage: String?

    private let persistence: ShelfPersistenceService
    private let actionDispatcher: ShelfItemActionPerforming
    private let filePicker: ShelfFilePicking
    private let fileRevealer: ShelfFileRevealing
    private let quickLook: ShelfQuickLooking
    private let dragItemProvider: ShelfItemDragging
    private let sharing: ShelfSharing
    private var isPersistenceAvailable = true
    private var actionMessageDismissal: DispatchWorkItem?

    init(
        persistence: ShelfPersistenceService = ShelfPersistenceService(),
        actionDispatcher: ShelfItemActionPerforming = ShelfItemActionDispatcher(),
        filePicker: ShelfFilePicking = SystemShelfFilePicker(),
        fileRevealer: ShelfFileRevealing = SystemShelfFileRevealer(),
        quickLook: ShelfQuickLooking = SystemShelfQuickLookController(),
        dragItemProvider: ShelfItemDragging = ShelfDragItemProvider(),
        sharing: ShelfSharing = SystemShelfSharingService()
    ) {
        self.persistence = persistence
        self.actionDispatcher = actionDispatcher
        self.filePicker = filePicker
        self.fileRevealer = fileRevealer
        self.quickLook = quickLook
        self.dragItemProvider = dragItemProvider
        self.sharing = sharing

        do {
            items = try persistence.restore()
        } catch {
            items = []
            isPersistenceAvailable = false
            actionMessage = "Shelf storage needs attention"
        }
    }

    func append(_ candidate: ShelfDropCandidate) {
        guard let item = ShelfItemNormalizer.item(from: candidate) else {
            return
        }

        let previousItems = items
        items.append(item)
        persistItems(restoring: previousItems)
    }

    func performAction(for item: ShelfItem) {
        actionDispatcher.performAction(for: item) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .opened:
                    self?.showActionMessage("Opened \(item.title)")
                case .copied:
                    self?.showActionMessage("Copied text")
                case .unavailable:
                    self?.showActionMessage("Reconnect \(item.title)")
                case .failed:
                    self?.showActionMessage("Couldn’t \(item.kind == .text ? "copy" : "open") \(item.title)")
                }
            }
        }
    }

    func reveal(_ item: ShelfItem) {
        guard case let .file(url) = item.payload, let url else {
            showActionMessage("Reconnect \(item.title)")
            return
        }

        let hasSecurityScope = url.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScope {
                url.stopAccessingSecurityScopedResource()
            }
        }

        showActionMessage(fileRevealer.reveal(url) ? "Revealed \(item.title)" : "Couldn’t reveal \(item.title)")
    }

    func preview(_ item: ShelfItem) {
        guard case let .file(url) = item.payload, let url else {
            showActionMessage("Preview is available for files")
            return
        }

        showActionMessage(quickLook.preview(url) ? "Previewing \(item.title)" : "Couldn’t preview \(item.title)")
    }

    func dragProvider(for item: ShelfItem) -> NSItemProvider {
        dragItemProvider.itemProvider(for: item)
    }

    func share(_ item: ShelfItem) {
        showActionMessage(sharing.share(item) ? "Ready to share \(item.title)" : "Couldn’t share \(item.title)")
    }

    func reconnect(_ item: ShelfItem) {
        guard item.kind == .file else {
            return
        }

        filePicker.chooseReplacement { [weak self] url in
            guard let self, let url else {
                self?.showActionMessage("Reconnect cancelled")
                return
            }

            let previousItems = self.items
            guard let index = self.items.firstIndex(where: { $0.id == item.id }) else {
                return
            }

            self.items[index] = ShelfItem(
                id: item.id,
                kind: .file,
                title: url.lastPathComponent,
                subtitle: ShelfItemKind.file.label,
                payload: .file(url),
                fileBookmarkData: nil
            )
            self.persistItems(restoring: previousItems, successMessage: "Reconnected \(url.lastPathComponent)")
        }
    }

    func remove(_ item: ShelfItem) {
        let previousItems = items
        items.removeAll { $0.id == item.id }
        persistItems(restoring: previousItems, successMessage: "Removed \(item.title)")
    }

    private func persistItems(restoring previousItems: [ShelfItem], successMessage: String? = nil) {
        guard isPersistenceAvailable else {
            items = previousItems
            showActionMessage("Shelf storage needs attention")
            return
        }

        do {
            items = try persistence.persist(items)
            if let successMessage {
                showActionMessage(successMessage)
            }
        } catch {
            items = previousItems
            showActionMessage("Couldn’t save \(previousItems.last?.title ?? "item")")
        }
    }

    private func showActionMessage(_ message: String) {
        actionMessageDismissal?.cancel()
        actionMessage = message

        let dismissal = DispatchWorkItem { [weak self] in
            self?.actionMessage = nil
        }
        actionMessageDismissal = dismissal
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: dismissal)
    }
}
