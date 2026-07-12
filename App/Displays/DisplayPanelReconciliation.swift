import Foundation

struct DisplayPanelReconciliation: Equatable {
    let identifiersToRemove: Set<String>
    let identifiersToCreate: Set<String>
    let identifiersToUpdate: Set<String>

    static func plan(
        existingIdentifiers: Set<String>,
        targetIdentifiers: Set<String>
    ) -> Self {
        Self(
            identifiersToRemove: existingIdentifiers.subtracting(targetIdentifiers),
            identifiersToCreate: targetIdentifiers.subtracting(existingIdentifiers),
            identifiersToUpdate: existingIdentifiers.intersection(targetIdentifiers)
        )
    }
}
