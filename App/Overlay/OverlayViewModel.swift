import Combine
import Foundation

final class OverlayViewModel: ObservableObject {
    @Published private(set) var state = OverlayState()
    @Published private(set) var isHovering = false
    @Published private(set) var isShelfDropTargeted = false
    @Published private(set) var isMirrorVisible = false

    private let preferences: AppPreferences
    private let shelfDropIngestion: ShelfDropIngestion
    let shelfStore: ShelfStore
    private var hoverWorkItem: DispatchWorkItem?

    init(
        preferences: AppPreferences,
        shelfDropIngestion: ShelfDropIngestion = ShelfDropIngestion(),
        shelfStore: ShelfStore = ShelfStore()
    ) {
        self.preferences = preferences
        self.shelfDropIngestion = shelfDropIngestion
        self.shelfStore = shelfStore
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

    func showMirror() {
        isMirrorVisible = true
    }

    func hideMirror() {
        isMirrorVisible = false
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
            guard let candidate else {
                return
            }

            DispatchQueue.main.async {
                self?.shelfStore.append(candidate)
            }
        }
        return true
    }

    private func cancelPendingHoverTransition() {
        hoverWorkItem?.cancel()
        hoverWorkItem = nil
    }

}
