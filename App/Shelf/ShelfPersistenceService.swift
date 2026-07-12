import Foundation

protocol ShelfBookmarking {
    func makeBookmark(for url: URL) throws -> Data
    func resolveBookmark(_ data: Data) throws -> ShelfBookmarkResolution
}

struct ShelfBookmarkResolution {
    let url: URL
    let refreshedBookmarkData: Data?
}

final class SystemShelfBookmarking: ShelfBookmarking {
    func makeBookmark(for url: URL) throws -> Data {
        try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    func resolveBookmark(_ data: Data) throws -> ShelfBookmarkResolution {
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: data,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        let refreshedBookmarkData = isStale ? try makeBookmark(for: url) : nil

        return ShelfBookmarkResolution(url: url, refreshedBookmarkData: refreshedBookmarkData)
    }
}

struct ShelfArchive: Codable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    var items: [ShelfArchiveItem]
}

struct ShelfArchiveItem: Codable, Equatable {
    enum Kind: String, Codable {
        case file
        case link
        case text
    }

    let id: UUID
    let kind: Kind
    let title: String
    let value: String?
    var bookmarkData: Data?
}

enum ShelfPersistenceError: Error {
    case unsupportedSchemaVersion(Int)
    case missingFileBookmark
    case invalidItem
}

final class ShelfArchiveStore {
    private let fileURL: URL
    private let fileManager: FileManager

    init(fileURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileURL = fileURL ?? Self.defaultFileURL
        self.fileManager = fileManager
    }

    func load() throws -> ShelfArchive {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return ShelfArchive(schemaVersion: ShelfArchive.currentSchemaVersion, items: [])
        }

        let archive = try JSONDecoder().decode(ShelfArchive.self, from: Data(contentsOf: fileURL))
        guard archive.schemaVersion == ShelfArchive.currentSchemaVersion else {
            throw ShelfPersistenceError.unsupportedSchemaVersion(archive.schemaVersion)
        }
        return archive
    }

    func save(_ archive: ShelfArchive) throws {
        try fileManager.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(archive).write(to: fileURL, options: .atomic)
    }

    private static var defaultFileURL: URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("com.gellasangamesh.nookbar", isDirectory: true)
        return directory.appendingPathComponent("Shelf.json")
    }
}

final class ShelfPersistenceService {
    private let archiveStore: ShelfArchiveStore
    private let bookmarking: ShelfBookmarking

    init(
        archiveStore: ShelfArchiveStore = ShelfArchiveStore(),
        bookmarking: ShelfBookmarking = SystemShelfBookmarking()
    ) {
        self.archiveStore = archiveStore
        self.bookmarking = bookmarking
    }

    func restore() throws -> [ShelfItem] {
        var archive = try archiveStore.load()
        var didRefreshBookmark = false

        let items = archive.items.compactMap { archiveItem -> ShelfItem? in
            switch archiveItem.kind {
            case .file:
                guard let bookmarkData = archiveItem.bookmarkData else {
                    return nil
                }

                do {
                    let resolution = try bookmarking.resolveBookmark(bookmarkData)
                    if let refreshedBookmarkData = resolution.refreshedBookmarkData,
                       let index = archive.items.firstIndex(where: { $0.id == archiveItem.id }) {
                        archive.items[index].bookmarkData = refreshedBookmarkData
                        didRefreshBookmark = true
                    }
                    return ShelfItem(
                        id: archiveItem.id,
                        kind: .file,
                        title: archiveItem.title,
                        subtitle: ShelfItemKind.file.label,
                        payload: .file(resolution.url),
                        fileBookmarkData: resolution.refreshedBookmarkData ?? bookmarkData
                    )
                } catch {
                    return ShelfItem(
                        id: archiveItem.id,
                        kind: .file,
                        title: archiveItem.title,
                        subtitle: "Reconnect file",
                        payload: .file(nil),
                        fileBookmarkData: bookmarkData
                    )
                }

            case .link:
                guard let value = archiveItem.value, let url = URL(string: value) else {
                    return nil
                }
                return ShelfItem(
                    id: archiveItem.id,
                    kind: .link,
                    title: archiveItem.title,
                    subtitle: ShelfItemKind.link.label,
                    payload: .link(url),
                    fileBookmarkData: nil
                )

            case .text:
                guard let value = archiveItem.value else {
                    return nil
                }
                return ShelfItem(
                    id: archiveItem.id,
                    kind: .text,
                    title: archiveItem.title,
                    subtitle: ShelfItemKind.text.label,
                    payload: .text(value),
                    fileBookmarkData: nil
                )
            }
        }

        if didRefreshBookmark {
            try archiveStore.save(archive)
        }

        return items
    }

    func persist(_ items: [ShelfItem]) throws -> [ShelfItem] {
        var persistedItems: [ShelfItem] = []
        var archiveItems: [ShelfArchiveItem] = []

        for item in items {
            switch item.payload {
            case let .file(url):
                let bookmarkData: Data
                if let existingBookmarkData = item.fileBookmarkData {
                    bookmarkData = existingBookmarkData
                } else if let url {
                    bookmarkData = try bookmarking.makeBookmark(for: url)
                } else {
                    throw ShelfPersistenceError.missingFileBookmark
                }

                persistedItems.append(
                    ShelfItem(
                        id: item.id,
                        kind: .file,
                        title: item.title,
                        subtitle: item.subtitle,
                        payload: .file(url),
                        fileBookmarkData: bookmarkData
                    )
                )
                archiveItems.append(
                    ShelfArchiveItem(
                        id: item.id,
                        kind: .file,
                        title: item.title,
                        value: nil,
                        bookmarkData: bookmarkData
                    )
                )

            case let .link(url):
                persistedItems.append(item)
                archiveItems.append(
                    ShelfArchiveItem(id: item.id, kind: .link, title: item.title, value: url.absoluteString, bookmarkData: nil)
                )

            case let .text(text):
                persistedItems.append(item)
                archiveItems.append(
                    ShelfArchiveItem(id: item.id, kind: .text, title: item.title, value: text, bookmarkData: nil)
                )
            }
        }

        try archiveStore.save(ShelfArchive(schemaVersion: ShelfArchive.currentSchemaVersion, items: archiveItems))
        return persistedItems
    }
}
