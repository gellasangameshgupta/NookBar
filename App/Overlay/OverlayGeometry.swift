import CoreGraphics

enum OverlayGeometry {
    static let hostSize = CGSize(width: 420, height: 264)

    static func hostFrame(screenFrame: CGRect) -> CGRect {
        CGRect(
            x: screenFrame.midX - hostSize.width / 2,
            y: screenFrame.maxY - hostSize.height,
            width: hostSize.width,
            height: hostSize.height
        )
    }

    static func surfaceFrame(screenFrame: CGRect, surfaceSize: CGSize) -> CGRect {
        CGRect(
            x: screenFrame.midX - surfaceSize.width / 2,
            y: screenFrame.maxY - surfaceSize.height,
            width: surfaceSize.width,
            height: surfaceSize.height
        )
    }
}
