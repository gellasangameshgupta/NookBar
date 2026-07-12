import Foundation

struct DisplayOption: Equatable, Identifiable {
    let identifier: String
    let name: String

    var id: String {
        identifier
    }
}

struct DisplaySelectionPickerOption: Equatable, Identifiable {
    let selection: DisplaySelection
    let title: String

    var id: String {
        selection.storageValue
    }
}

enum DisplaySelectionPickerOptions {
    static func make(
        availableDisplays: [DisplayOption],
        selected: DisplaySelection
    ) -> [DisplaySelectionPickerOption] {
        var options = [
            DisplaySelectionPickerOption(selection: .allDisplays, title: "All displays")
        ]

        options += availableDisplays.map {
            DisplaySelectionPickerOption(selection: .display(id: $0.identifier), title: $0.name)
        }

        if case let .display(id) = selected,
           !availableDisplays.contains(where: { $0.identifier == id }) {
            options.append(
                DisplaySelectionPickerOption(
                    selection: selected,
                    title: "Unavailable display (\(id.prefix(8)))"
                )
            )
        }

        return options
    }
}
