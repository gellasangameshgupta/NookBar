import AppKit
import Foundation

protocol ShelfFilePicking {
    func chooseReplacement(completion: @escaping (URL?) -> Void)
}

protocol ShelfFileRevealing {
    func reveal(_ url: URL) -> Bool
}

final class SystemShelfFilePicker: ShelfFilePicking {
    func chooseReplacement(completion: @escaping (URL?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = "Choose the file to reconnect"
        panel.prompt = "Reconnect"

        completion(panel.runModal() == .OK ? panel.url : nil)
    }
}

final class SystemShelfFileRevealer: ShelfFileRevealing {
    func reveal(_ url: URL) -> Bool {
        NSWorkspace.shared.activateFileViewerSelecting([url])
        return true
    }
}
