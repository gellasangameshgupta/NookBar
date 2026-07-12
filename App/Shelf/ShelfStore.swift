import Combine
import Foundation

final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem]
    @Published private(set) var actionMessage: String?

    private let persistence: ShelfPersistenceService
    private let actionDispatcher: ShelfItemActionPerforming
    private var isPersistenceAvailable = true
    private var actionMessageDismissal: DispatchWorkItem?

    init(
        persistence: ShelfPersistenceService = ShelfPersistenceService(),
        actionDispatcher: ShelfItemActionPerforming = ShelfItemActionDispatcher()
    ) {
        self.persistence = persistence
        self.actionDispatcher = actionDispatcher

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

        items.append(item)
        persistItems()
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

    private func persistItems() {
        guard isPersistenceAvailable else {
            showActionMessage("Shelf storage needs attention")
            return
        }

        do {
            items = try persistence.persist(items)
        } catch {
            showActionMessage("Couldn’t save \(items.last?.title ?? "item")")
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
