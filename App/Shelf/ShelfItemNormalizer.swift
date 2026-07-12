import Foundation

enum ShelfDropCandidate: Equatable {
    case file(URL)
    case link(URL)
    case text(String)
}

enum ShelfItemNormalizer {
    static func item(from candidate: ShelfDropCandidate) -> ShelfItem? {
        switch candidate {
        case let .file(url):
            guard url.isFileURL, !url.lastPathComponent.isEmpty else {
                return nil
            }

            return ShelfItem(
                id: UUID(),
                kind: .file,
                title: url.lastPathComponent,
                subtitle: ShelfItemKind.file.label,
                payload: .file(url),
                fileBookmarkData: nil
            )

        case let .link(url):
            guard let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) else {
                return nil
            }

            return ShelfItem(
                id: UUID(),
                kind: .link,
                title: url.host(percentEncoded: false) ?? url.absoluteString,
                subtitle: ShelfItemKind.link.label,
                payload: .link(url),
                fileBookmarkData: nil
            )

        case let .text(text):
            let normalizedText = text
                .components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty }
                .joined(separator: " ")

            guard !normalizedText.isEmpty else {
                return nil
            }

            return ShelfItem(
                id: UUID(),
                kind: .text,
                title: abbreviated(normalizedText),
                subtitle: ShelfItemKind.text.label,
                payload: .text(normalizedText),
                fileBookmarkData: nil
            )
        }
    }

    private static func abbreviated(_ text: String, limit: Int = 48) -> String {
        guard text.count > limit else {
            return text
        }

        return "\(text.prefix(limit))…"
    }
}
