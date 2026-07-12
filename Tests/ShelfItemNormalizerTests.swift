import XCTest
@testable import NookBar

final class ShelfItemNormalizerTests: XCTestCase {
    func testFileCandidateKeepsOnlyPresentationMetadata() {
        let item = ShelfItemNormalizer.item(from: .file(URL(fileURLWithPath: "/Users/example/Projects/brief.pdf")))

        XCTAssertEqual(item?.kind, .file)
        XCTAssertEqual(item?.title, "brief.pdf")
        XCTAssertEqual(item?.subtitle, "File")
        XCTAssertEqual(item?.payload, .file(URL(fileURLWithPath: "/Users/example/Projects/brief.pdf")))
    }

    func testHTTPSLinkUsesItsHostForTheShelfTitle() {
        let item = ShelfItemNormalizer.item(from: .link(URL(string: "https://openai.com/research")!))

        XCTAssertEqual(item?.kind, .link)
        XCTAssertEqual(item?.title, "openai.com")
        XCTAssertEqual(item?.subtitle, "Link")
        XCTAssertEqual(item?.payload, .link(URL(string: "https://openai.com/research")!))
    }

    func testTextCollapsesWhitespaceAndAbbreviatesLongContent() {
        let item = ShelfItemNormalizer.item(from: .text("  A short\n\nidea for the shelf  "))
        let longItem = ShelfItemNormalizer.item(from: .text(String(repeating: "a", count: 49)))

        XCTAssertEqual(item?.kind, .text)
        XCTAssertEqual(item?.title, "A short idea for the shelf")
        XCTAssertEqual(item?.payload, .text("A short idea for the shelf"))
        XCTAssertEqual(longItem?.title.count, 49)
        XCTAssertTrue(longItem?.title.hasSuffix("…") == true)
    }

    func testEmptyTextAndUnsupportedLinksAreRejected() {
        XCTAssertNil(ShelfItemNormalizer.item(from: .text(" \n\t ")))
        XCTAssertNil(ShelfItemNormalizer.item(from: .link(URL(string: "ftp://example.com/archive")!)))
    }
}
