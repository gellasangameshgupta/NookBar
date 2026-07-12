import Combine
import Foundation

final class OverlayViewModel: ObservableObject {
    @Published private(set) var state = OverlayState()
    @Published private(set) var isHovering = false
    @Published private(set) var shelfItems: [ShelfItem] = []
    @Published private(set) var isShelfDropTargeted = false
    @Published private(set) var shelfActionMessage: String?

    private let preferences: AppPreferences
    private let shelfDropIngestion: ShelfDropIngestion
    private let shelfItemActionDispatcher: ShelfItemActionPerforming
    private var hoverWorkItem: DispatchWorkItem?
    private var shelfActionMessageDismissal: DispatchWorkItem?

    init(
        preferences: AppPreferences,
        shelfDropIngestion: ShelfDropIngestion = ShelfDropIngestion(),
        shelfItemActionDispatcher: ShelfItemActionPerforming = ShelfItemActionDispatcher()
    ) {
        self.preferences = preferences
        self.shelfDropIngestion = shelfDropIngestion
        self.shelfItemActionDispatcher = shelfItemActionDispatcher
    }

    var presentation: OverlayPresentation {
        state.presentation
    }

    var panelSize: CGSize {
        presentation.panelSize
    }

    func toggle() {
        cancelPendingHoverTransition()
        state.toggle()
    }

    func updateHover(isInside: Bool) {
        cancelPendingHoverTransition()

        if isInside {
            isHovering = true
        }

        switch HoverTransitionPlanner.transition(
            isInside: isInside,
            isExpansionEnabled: preferences.expandsOnHover,
            expansionDelay: preferences.hoverOpenDelay
        ) {
        case .none:
            return
        case let .expand(after: delay):
            let hoverWorkItem = DispatchWorkItem { [weak self] in
                guard let self else {
                    return
                }

                self.state.openFromHover()
            }
            self.hoverWorkItem = hoverWorkItem
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: hoverWorkItem)
        case let .collapse(after: delay):
            let hoverWorkItem = DispatchWorkItem { [weak self] in
                guard let self else {
                    return
                }

                self.isHovering = false
                self.state.closeFromHover()
            }
            self.hoverWorkItem = hoverWorkItem
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: hoverWorkItem)
        }
    }

    func collapse() {
        cancelPendingHoverTransition()
        state.collapse()
    }

    func updateShelfDropTargeted(_ isTargeted: Bool) {
        isShelfDropTargeted = isTargeted

        guard isTargeted else {
            return
        }

        cancelPendingHoverTransition()
        state.openForShelfDrop()
    }

    @discardableResult
    func ingestShelfDrop(_ providers: [NSItemProvider]) -> Bool {
        guard !providers.isEmpty else {
            return false
        }

        shelfDropIngestion.ingest(providers: providers) { [weak self] candidate in
            guard let candidate, let item = ShelfItemNormalizer.item(from: candidate) else {
                return
            }

            DispatchQueue.main.async {
                self?.shelfItems.append(item)
            }
        }
        return true
    }

    func performShelfAction(for item: ShelfItem) {
        let result = shelfItemActionDispatcher.performAction(for: item)

        switch result {
        case .opened:
            showShelfActionMessage("Opened \(item.title)")
        case .copied:
            showShelfActionMessage("Copied text")
        case .failed:
            showShelfActionMessage("Couldn’t \(item.kind == .text ? "copy" : "open") \(item.title)")
        }
    }

    private func cancelPendingHoverTransition() {
        hoverWorkItem?.cancel()
        hoverWorkItem = nil
    }

    private func showShelfActionMessage(_ message: String) {
        shelfActionMessageDismissal?.cancel()
        shelfActionMessage = message

        let dismissal = DispatchWorkItem { [weak self] in
            self?.shelfActionMessage = nil
        }
        shelfActionMessageDismissal = dismissal
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: dismissal)
    }
}
