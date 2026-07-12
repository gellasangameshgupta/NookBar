import CoreGraphics

enum OverlayPresentation: Equatable {
    case compact
    case expanded

    var panelSize: CGSize {
        NookBarSurfaceMetrics.forPresentation(self).size
    }
}

struct OverlayState: Equatable {
    private(set) var presentation: OverlayPresentation = .compact

    mutating func toggle() {
        presentation = presentation == .compact ? .expanded : .compact
    }

    mutating func openFromHover() {
        presentation = .expanded
    }

    mutating func openForShelfDrop() {
        presentation = .expanded
    }

    mutating func closeFromHover() {
        presentation = .compact
    }

    mutating func collapse() {
        presentation = .compact
    }
}
