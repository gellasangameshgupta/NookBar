import XCTest
@testable import NookBar

final class NookBarSurfaceMetricsTests: XCTestCase {
    func testCompactMetricsFollowTheReferenceNotchProportions() {
        let metrics = NookBarSurfaceMetrics.forPresentation(.compact)

        XCTAssertEqual(metrics.size, CGSize(width: 144, height: 34))
        XCTAssertEqual(metrics.topCornerRadius, 6)
        XCTAssertEqual(metrics.bottomCornerRadius, 14)
    }

    func testExpandedMetricsUseLargerCornersAndASeparateHeaderRegion() {
        let metrics = NookBarSurfaceMetrics.forPresentation(.expanded)

        XCTAssertEqual(metrics.size, OverlayGeometry.hostSize)
        XCTAssertEqual(metrics.topCornerRadius, 19)
        XCTAssertEqual(metrics.bottomCornerRadius, 24)
        XCTAssertEqual(metrics.headerHeight, 52)
    }
}
