import XCTest
@testable import NookBar

final class ShelfPersistenceServiceTests: XCTestCase {
    func testPersistRoundTripsTextAndLinkItems() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let service = ShelfPersistenceService(archiveStore: archiveStore, bookmarking: TestShelfBookmarking())
        let linkURL = try XCTUnwrap(URL(string: "https://openai.com/research"))
        let items = [
            shelfItem(kind: .text, title: "Meeting notes", payload: .text("Keep this note")),
            shelfItem(kind: .link, title: "OpenAI", payload: .link(linkURL))
        ]

        _ = try service.persist(items)
        let restoredItems = try service.restore()

        XCTAssertEqual(restoredItems.map(\.payload), [.text("Keep this note"), .link(linkURL)])
        XCTAssertEqual(restoredItems.map(\.title), ["Meeting notes", "OpenAI"])
    }

    func testFilePersistenceCreatesAndRestoresBookmark() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let fileURL = URL(fileURLWithPath: "/Users/example/brief.pdf")
        let bookmark = Data([1, 2, 3])
        let bookmarking = TestShelfBookmarking(
            createdBookmarks: [fileURL: bookmark],
            resolutions: [bookmark: .success(ShelfBookmarkResolution(url: fileURL, refreshedBookmarkData: nil))]
        )
        let service = ShelfPersistenceService(archiveStore: archiveStore, bookmarking: bookmarking)

        let persistedItems = try service.persist([shelfItem(kind: .file, title: "brief.pdf", payload: .file(fileURL))])
        let restoredItems = try service.restore()

        XCTAssertEqual(bookmarking.createdURLs, [fileURL])
        XCTAssertEqual(persistedItems.first?.fileBookmarkData, bookmark)
        XCTAssertEqual(restoredItems.first?.payload, .file(fileURL))
        XCTAssertEqual(restoredItems.first?.fileBookmarkData, bookmark)
    }

    func testUnresolvableFileBookmarkStaysVisibleAsReconnectItem() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let bookmark = Data([9, 9, 9])
        try archiveStore.save(
            ShelfArchive(
                schemaVersion: ShelfArchive.currentSchemaVersion,
                items: [ShelfArchiveItem(id: UUID(), kind: .file, title: "missing.pdf", value: nil, bookmarkData: bookmark)]
            )
        )
        let service = ShelfPersistenceService(
            archiveStore: archiveStore,
            bookmarking: TestShelfBookmarking(resolutions: [bookmark: .failure(TestBookmarkError.unavailable)])
        )

        let restoredItem = try XCTUnwrap(service.restore().first)

        XCTAssertEqual(restoredItem.payload, .file(nil))
        XCTAssertEqual(restoredItem.subtitle, "Reconnect file")
        XCTAssertEqual(restoredItem.fileBookmarkData, bookmark)
        XCTAssertFalse(restoredItem.isAvailable)
    }

    func testStaleBookmarkRefreshRewritesArchive() throws {
        let archiveStore = ShelfArchiveStore(fileURL: uniqueArchiveURL())
        let oldBookmark = Data([1])
        let refreshedBookmark = Data([2])
        let fileURL = URL(fileURLWithPath: "/Users/example/moved.pdf")
        try archiveStore.save(
            ShelfArchive(
                schemaVersion: ShelfArchive.currentSchemaVersion,
                items: [ShelfArchiveItem(id: UUID(), kind: .file, title: "moved.pdf", value: nil, bookmarkData: oldBookmark)]
            )
        )
        let service = ShelfPersistenceService(
            archiveStore: archiveStore,
            bookmarking: TestShelfBookmarking(
                resolutions: [oldBookmark: .success(ShelfBookmarkResolution(url: fileURL, refreshedBookmarkData: refreshedBookmark))]
            )
        )

        let restoredItem = try XCTUnwrap(service.restore().first)

        XCTAssertEqual(restoredItem.payload, .file(fileURL))
        XCTAssertEqual(restoredItem.fileBookmarkData, refreshedBookmark)
        XCTAssertEqual(try archiveStore.load().items.first?.bookmarkData, refreshedBookmark)
    }

    private func shelfItem(kind: ShelfItemKind, title: String, payload: ShelfItemPayload) -> ShelfItem {
        ShelfItem(id: UUID(), kind: kind, title: title, subtitle: kind.label, payload: payload, fileBookmarkData: nil)
    }

    private func uniqueArchiveURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("NookBarTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("Shelf.json")
    }
}

private enum TestBookmarkError: Error {
    case unavailable
}

private final class TestShelfBookmarking: ShelfBookmarking {
    private let createdBookmarks: [URL: Data]
    private let resolutions: [Data: Result<ShelfBookmarkResolution, Error>]
    private(set) var createdURLs: [URL] = []

    init(
        createdBookmarks: [URL: Data] = [:],
        resolutions: [Data: Result<ShelfBookmarkResolution, Error>] = [:]
    ) {
        self.createdBookmarks = createdBookmarks
        self.resolutions = resolutions
    }

    func makeBookmark(for url: URL) throws -> Data {
        createdURLs.append(url)
        guard let bookmark = createdBookmarks[url] else {
            throw TestBookmarkError.unavailable
        }
        return bookmark
    }

    func resolveBookmark(_ data: Data) throws -> ShelfBookmarkResolution {
        guard let result = resolutions[data] else {
            throw TestBookmarkError.unavailable
        }
        return try result.get()
    }
}
