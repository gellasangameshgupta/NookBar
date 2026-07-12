import Foundation

enum HoverTransition: Equatable {
    case none
    case expand(after: TimeInterval)
    case collapse(after: TimeInterval)
}

enum HoverTransitionPlanner {
    static let defaultExpansionDelay: TimeInterval = 0.3
    static let collapseDelay: TimeInterval = 0.1

    static func transition(
        isInside: Bool,
        isExpansionEnabled: Bool,
        expansionDelay: TimeInterval = defaultExpansionDelay
    ) -> HoverTransition {
        if isInside {
            guard isExpansionEnabled else {
                return .none
            }

            return .expand(after: min(max(expansionDelay, 0), 1))
        }

        return .collapse(after: collapseDelay)
    }
}
