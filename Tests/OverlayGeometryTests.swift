import CoreGraphics
import XCTest
@testable import NookBar

final class OverlayGeometryTests: XCTestCase {
    private let screenFrame = CGRect(x: 100, y: 200, width: 1_440, height: 900)

    func testHostIsCenteredAtTheTopOfTheScreen() {
        let frame = OverlayGeometry.hostFrame(screenFrame: screenFrame)

        XCTAssertEqual(frame, CGRect(x: 610, y: 836, width: 420, height: 264))
    }

    func testCompactSurfaceIsCenteredInsideTheHostAtTheTopOfTheScreen() {
        let frame = OverlayGeometry.surfaceFrame(
            screenFrame: screenFrame,
            surfaceSize: .init(width: 144, height: 34)
        )

        XCTAssertEqual(frame, CGRect(x: 748, y: 1_066, width: 144, height: 34))
    }

    func testExpandedSurfaceFillsTheHostAtTheTopOfTheScreen() {
        let frame = OverlayGeometry.surfaceFrame(
            screenFrame: screenFrame,
            surfaceSize: .init(width: 420, height: 264)
        )

        XCTAssertEqual(frame, OverlayGeometry.hostFrame(screenFrame: screenFrame))
    }
}
