import Combine
import Foundation

final class OverlayViewModel: ObservableObject {
    @Published private(set) var state = OverlayState()
    @Published private(set) var isHovering = false

    private let preferences: AppPreferences
    private var hoverWorkItem: DispatchWorkItem?

    init(preferences: AppPreferences) {
        self.preferences = preferences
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

    private func cancelPendingHoverTransition() {
        hoverWorkItem?.cancel()
        hoverWorkItem = nil
    }
}
