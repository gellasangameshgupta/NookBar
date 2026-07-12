import XCTest
@testable import NookBar

final class ShelfSharingTests: XCTestCase {
    func testShareForwardsTheSelectedShelfItem() {
        let sharing = TestSharing()
        let item = ShelfItem(id: UUID(), kind: .text, title: "Note", subtitle: "Text", payload: .text("Keep this"), fileBookmarkData: nil)
        let store = ShelfStore(sharing: sharing)

        store.share(item)

        XCTAssertEqual(sharing.sharedItems, [item])
    }
}

private final class TestSharing: ShelfSharing {
    private(set) var sharedItems: [ShelfItem] = []

    func share(_ item: ShelfItem) -> Bool {
        sharedItems.append(item)
        return true
    }
}
