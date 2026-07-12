import XCTest
import UniformTypeIdentifiers
@testable import NookBar

final class ShelfPresentationServiceTests: XCTestCase {
    func testFileDragProviderExportsFileURL() {
        let provider = ShelfDragItemProvider().itemProvider(for: item(payload: .file(URL(fileURLWithPath: "/Users/example/brief.pdf"))))

        XCTAssertTrue(provider.registeredTypeIdentifiers.contains(UTType.fileURL.identifier))
    }

    func testLinkAndTextDragProvidersPreserveTheirNativeTypes() {
        let linkProvider = ShelfDragItemProvider().itemProvider(for: item(payload: .link(URL(string: "https://openai.com")!)))
        let textProvider = ShelfDragItemProvider().itemProvider(for: item(payload: .text("Keep this")))

        XCTAssertTrue(linkProvider.hasItemConformingToTypeIdentifier(UTType.url.identifier))
        XCTAssertTrue(textProvider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier))
    }

    func testPreviewForwardsTheResolvedFileURL() {
        let quickLook = TestQuickLook()
        let fileURL = URL(fileURLWithPath: "/Users/example/brief.pdf")
        let store = ShelfStore(quickLook: quickLook)

        store.preview(item(payload: .file(fileURL)))

        XCTAssertEqual(quickLook.previewedURLs, [fileURL])
    }

    private func item(payload: ShelfItemPayload) -> ShelfItem {
        let kind: ShelfItemKind
        switch payload {
        case .file: kind = .file
        case .link: kind = .link
        case .text: kind = .text
        }
        return ShelfItem(id: UUID(), kind: kind, title: "Example", subtitle: kind.label, payload: payload, fileBookmarkData: nil)
    }
}

private final class TestQuickLook: ShelfQuickLooking {
    private(set) var previewedURLs: [URL] = []

    func preview(_ url: URL) -> Bool {
        previewedURLs.append(url)
        return true
    }
}
