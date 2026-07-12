import AppKit
import SwiftUI

struct NookBarOverlayView: View {
    @ObservedObject var viewModel: OverlayViewModel
    @ObservedObject var batteryMonitor: BatteryStatusMonitor
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack(alignment: .top) {
            surface
        }
        .frame(width: OverlayGeometry.hostSize.width, height: OverlayGeometry.hostSize.height, alignment: .top)
    }

    private var surface: some View {
        ZStack {
            surfaceBackground
            content
        }
        .frame(width: metrics.size.width, height: metrics.size.height)
        .clipShape(surfaceShape)
        .overlay {
            surfaceShape
                .strokeBorder(.white.opacity(usesAccessibleFallback ? 0.18 : 0.28), lineWidth: 0.8)
        }
        .scaleEffect(viewModel.isHovering && viewModel.presentation == .compact ? 1.025 : 1, anchor: .top)
        .shadow(
            color: .black.opacity(showsDepth ? 0.38 : 0),
            radius: showsDepth ? 8 : 0,
            y: showsDepth ? 4 : 0
        )
        .contentShape(surfaceShape)
        .onHover(perform: viewModel.updateHover)
        .onTapGesture(perform: viewModel.toggle)
        .animation(
            reduceMotion
                ? .easeOut(duration: 0.12)
                : presentationAnimation,
            value: viewModel.presentation
        )
        .animation(
            reduceMotion
                ? .easeOut(duration: 0.12)
                : .interactiveSpring(response: 0.38, dampingFraction: 0.8, blendDuration: 0),
            value: viewModel.isHovering
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("NookBar")
    }

    @ViewBuilder
    private var surfaceBackground: some View {
        switch viewModel.presentation {
        case .compact:
            glassBackdrop(in: surfaceShape, interactive: true, fallbackColor: compactFallbackColor)
        case .expanded:
            expandedContentBackdrop
        }
    }

    @ViewBuilder
    private var expandedContentBackdrop: some View {
        if usesAccessibleFallback {
            surfaceShape.fill(Color(red: 0.06, green: 0.08, blue: 0.09))
        } else {
            surfaceShape
                .fill(.regularMaterial)
                .overlay {
                    surfaceShape.fill(Color(red: 0.04, green: 0.06, blue: 0.07).opacity(0.88))
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.presentation {
        case .compact:
            compactContent
        case .expanded:
            expandedContent
        }
    }

    private var compactContent: some View {
        HStack(spacing: 8) {
            Image(systemName: batteryMonitor.status.symbolName)
                .foregroundStyle(batteryMonitor.status.isCharging ? Color(red: 0.43, green: 0.86, blue: 0.69) : .white)
            Text("NookBar")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
            if batteryMonitor.status.isAvailable {
                Text(batteryMonitor.status.compactLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var expandedContent: some View {
        VStack(spacing: 0) {
            expandedHeader

            VStack(alignment: .leading, spacing: 14) {
                Spacer()

                HStack(spacing: 16) {
                    Image(systemName: batteryMonitor.status.symbolName)
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(
                            batteryMonitor.status.isCharging
                                ? Color(red: 0.43, green: 0.86, blue: 0.69)
                                : .white
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(batteryMonitor.status.chargePercentage.map { "\($0)%" } ?? "Battery")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(batteryMonitor.status.detailLabel)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                }

                if let percentage = batteryMonitor.status.chargePercentage {
                    ProgressView(value: Double(percentage), total: 100)
                        .tint(batteryMonitor.status.isCharging ? Color(red: 0.43, green: 0.86, blue: 0.69) : .white)
                }

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private var expandedHeader: some View {
        HStack {
            Label("NookBar", systemImage: "rectangle.topthird.inset.filled")
                .font(.headline)
                .foregroundStyle(.white)
            Spacer()
            Button(action: viewModel.collapse) {
                Image(systemName: "chevron.up")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.white.opacity(0.78))
            .accessibilityLabel("Collapse NookBar")
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, minHeight: metrics.headerHeight)
        .background {
            glassBackdrop(in: headerShape, interactive: true, fallbackColor: headerFallbackColor)
        }
    }

    @ViewBuilder
    private func glassBackdrop<S: Shape>(
        in shape: S,
        interactive: Bool,
        fallbackColor: Color
    ) -> some View {
        if #available(macOS 26.0, *), !usesAccessibleFallback {
            Color.clear
                .glassEffect(
                    .regular.tint(Color.black.opacity(0.42)).interactive(interactive),
                    in: shape
                )
        } else if usesAccessibleFallback {
            shape.fill(fallbackColor)
        } else {
            shape
                .fill(.regularMaterial)
                .overlay {
                    shape.fill(fallbackColor.opacity(0.76))
                }
        }
    }

    private var metrics: NookBarSurfaceMetrics {
        NookBarSurfaceMetrics.forPresentation(viewModel.presentation)
    }

    private var surfaceShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: metrics.topCornerRadius,
            bottomLeadingRadius: metrics.bottomCornerRadius,
            bottomTrailingRadius: metrics.bottomCornerRadius,
            topTrailingRadius: metrics.topCornerRadius,
            style: .continuous
        )
    }

    private var headerShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: metrics.topCornerRadius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: metrics.topCornerRadius,
            style: .continuous
        )
    }

    private var compactFallbackColor: Color {
        Color(red: 0.05, green: 0.07, blue: 0.08)
    }

    private var headerFallbackColor: Color {
        Color(red: 0.08, green: 0.11, blue: 0.12)
    }

    private var usesAccessibleFallback: Bool {
        reduceTransparency || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }

    private var showsDepth: Bool {
        viewModel.presentation == .expanded || viewModel.isHovering
    }

    private var presentationAnimation: Animation {
        viewModel.presentation == .expanded
            ? .spring(response: 0.42, dampingFraction: 0.8)
            : .spring(response: 0.45, dampingFraction: 1)
    }
}
