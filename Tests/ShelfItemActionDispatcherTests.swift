import XCTest
@testable import NookBar

final class ShelfItemActionDispatcherTests: XCTestCase {
    func testFileActionOpensTheOriginalFileURL() {
        let handler = TestShelfItemActionHandler()
        let dispatcher = ShelfItemActionDispatcher(handler: handler)
        let fileURL = URL(fileURLWithPath: "/Users/example/brief.pdf")

        let result = dispatcher.performAction(for: item(kind: .file, payload: .file(fileURL)))

        XCTAssertEqual(result, .opened)
        XCTAssertEqual(handler.openedURLs, [fileURL])
    }

    func testLinkActionOpensTheOriginalLinkURL() {
        let handler = TestShelfItemActionHandler()
        let dispatcher = ShelfItemActionDispatcher(handler: handler)
        let linkURL = URL(string: "https://openai.com/research")!

        let result = dispatcher.performAction(for: item(kind: .link, payload: .link(linkURL)))

        XCTAssertEqual(result, .opened)
        XCTAssertEqual(handler.openedURLs, [linkURL])
    }

    func testTextActionCopiesTheOriginalText() {
        let handler = TestShelfItemActionHandler()
        let dispatcher = ShelfItemActionDispatcher(handler: handler)

        let result = dispatcher.performAction(for: item(kind: .text, payload: .text("Keep this note")))

        XCTAssertEqual(result, .copied)
        XCTAssertEqual(handler.copiedTexts, ["Keep this note"])
    }

    private func item(kind: ShelfItemKind, payload: ShelfItemPayload) -> ShelfItem {
        ShelfItem(id: UUID(), kind: kind, title: "Example", subtitle: kind.label, payload: payload)
    }
}

private final class TestShelfItemActionHandler: ShelfItemActionHandling {
    private(set) var openedURLs: [URL] = []
    private(set) var copiedTexts: [String] = []

    func open(_ url: URL) -> Bool {
        openedURLs.append(url)
        return true
    }

    func copy(_ text: String) -> Bool {
        copiedTexts.append(text)
        return true
    }
}
