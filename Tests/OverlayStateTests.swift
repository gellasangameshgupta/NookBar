import XCTest
@testable import NookBar

final class OverlayStateTests: XCTestCase {
    func testHoverStateCanOpenAndCloseTheSurface() {
        var state = OverlayState()

        state.openFromHover()
        XCTAssertEqual(state.presentation, .expanded)

        state.closeFromHover()
        XCTAssertEqual(state.presentation, .compact)
    }

    func testClickToggleAlternatesPresentation() {
        var state = OverlayState()

        state.toggle()
        XCTAssertEqual(state.presentation, .expanded)

        state.toggle()
        XCTAssertEqual(state.presentation, .compact)
    }
}
