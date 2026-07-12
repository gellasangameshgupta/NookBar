import CoreGraphics

struct NookBarSurfaceMetrics: Equatable {
    let size: CGSize
    let topCornerRadius: CGFloat
    let bottomCornerRadius: CGFloat
    let headerHeight: CGFloat

    static func forPresentation(_ presentation: OverlayPresentation) -> Self {
        switch presentation {
        case .compact:
            Self(
                size: CGSize(width: 144, height: 34),
                topCornerRadius: 6,
                bottomCornerRadius: 14,
                headerHeight: 34
            )
        case .expanded:
            Self(
                size: CGSize(width: 420, height: 264),
                topCornerRadius: 19,
                bottomCornerRadius: 24,
                headerHeight: 52
            )
        }
    }
}
