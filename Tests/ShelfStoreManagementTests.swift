import XCTest
@testable import NookBar

final class ShelfStoreManagementTests: XCTestCase {
    func testRemovePersistsOnlyRemainingItems() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let removedID = UUID()
        try archiveStore.save(
            ShelfArchive(
                schemaVersion: ShelfArchive.currentSchemaVersion,
                items: [
                    ShelfArchiveItem(id: removedID, kind: .text, title: "Discard", value: "Discard", bookmarkData: nil),
                    ShelfArchiveItem(id: UUID(), kind: .text, title: "Keep", value: "Keep", bookmarkData: nil)
                ]
            )
        )
        let store = ShelfStore(persistence: ShelfPersistenceService(archiveStore: archiveStore, bookmarking: ManagementBookmarking()))

        store.remove(try XCTUnwrap(store.items.first { $0.id == removedID }))

        XCTAssertEqual(store.items.map(\.title), ["Keep"])
        XCTAssertEqual(try archiveStore.load().items.map(\.title), ["Keep"])
    }

    func testReconnectReplacesUnavailableFileBookmark() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let oldBookmark = Data([1])
        let newBookmark = Data([2])
        let replacementURL = URL(fileURLWithPath: "/Users/example/reconnected.pdf")
        try archiveStore.save(
            ShelfArchive(
                schemaVersion: ShelfArchive.currentSchemaVersion,
                items: [ShelfArchiveItem(id: UUID(), kind: .file, title: "missing.pdf", value: nil, bookmarkData: oldBookmark)]
            )
        )
        let store = ShelfStore(
            persistence: ShelfPersistenceService(
                archiveStore: archiveStore,
                bookmarking: ManagementBookmarking(createdBookmarks: [replacementURL: newBookmark])
            ),
            filePicker: ManagementFilePicker(url: replacementURL)
        )

        store.reconnect(try XCTUnwrap(store.items.first))

        XCTAssertEqual(store.items.first?.payload, .file(replacementURL))
        XCTAssertEqual(store.items.first?.fileBookmarkData, newBookmark)
        XCTAssertEqual(try archiveStore.load().items.first?.bookmarkData, newBookmark)
    }

    func testRevealUsesTheResolvedFileURL() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let bookmark = Data([3])
        let fileURL = URL(fileURLWithPath: "/Users/example/brief.pdf")
        try archiveStore.save(
            ShelfArchive(
                schemaVersion: ShelfArchive.currentSchemaVersion,
                items: [ShelfArchiveItem(id: UUID(), kind: .file, title: "brief.pdf", value: nil, bookmarkData: bookmark)]
            )
        )
        let revealer = ManagementFileRevealer()
        let store = ShelfStore(
            persistence: ShelfPersistenceService(
                archiveStore: archiveStore,
                bookmarking: ManagementBookmarking(resolutions: [bookmark: .success(ShelfBookmarkResolution(url: fileURL, refreshedBookmarkData: nil))])
            ),
            fileRevealer: revealer
        )

        store.reveal(try XCTUnwrap(store.items.first))

        XCTAssertEqual(revealer.revealedURLs, [fileURL])
    }

    private func uniqueArchiveURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("NookBarManagementTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("Shelf.json")
    }
}

private enum ManagementTestError: Error {
    case unavailable
}

private final class ManagementBookmarking: ShelfBookmarking {
    let createdBookmarks: [URL: Data]
    let resolutions: [Data: Result<ShelfBookmarkResolution, Error>]

    init(createdBookmarks: [URL: Data] = [:], resolutions: [Data: Result<ShelfBookmarkResolution, Error>] = [:]) {
        self.createdBookmarks = createdBookmarks
        self.resolutions = resolutions
    }

    func makeBookmark(for url: URL) throws -> Data {
        guard let bookmark = createdBookmarks[url] else {
            throw ManagementTestError.unavailable
        }
        return bookmark
    }

    func resolveBookmark(_ data: Data) throws -> ShelfBookmarkResolution {
        guard let result = resolutions[data] else {
            throw ManagementTestError.unavailable
        }
        return try result.get()
    }
}

private final class ManagementFilePicker: ShelfFilePicking {
    let url: URL?

    init(url: URL?) {
        self.url = url
    }

    func chooseReplacement(completion: @escaping (URL?) -> Void) {
        completion(url)
    }
}

private final class ManagementFileRevealer: ShelfFileRevealing {
    private(set) var revealedURLs: [URL] = []

    func reveal(_ url: URL) -> Bool {
        revealedURLs.append(url)
        return true
    }
}
