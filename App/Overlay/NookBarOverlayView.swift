import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct NookBarOverlayView: View {
    @ObservedObject var viewModel: OverlayViewModel
    @ObservedObject var batteryMonitor: BatteryStatusMonitor
    @ObservedObject var shelfStore: ShelfStore
    @ObservedObject var calendarMonitor: CalendarStatusMonitor
    @ObservedObject var cameraMonitor: CameraMirrorMonitor
    @ObservedObject var musicMonitor: MusicActivityMonitor
    @ObservedObject var preferences: AppPreferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack(alignment: .top) {
            surface
        }
        .frame(width: OverlayGeometry.hostSize.width, height: OverlayGeometry.hostSize.height, alignment: .top)
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onDrop(
                    of: [UTType.fileURL.identifier, UTType.url.identifier, UTType.plainText.identifier],
                    isTargeted: shelfDropTargetBinding,
                    perform: viewModel.ingestShelfDrop
                )
        }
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
            if showsMusicSneakPeek, let snapshot = musicMonitor.snapshot {
                Image(systemName: snapshot.isPlaying ? "music.note" : "pause.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(musicAccent)
                Text(snapshot.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(snapshot.artist)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.58))
                    .lineLimit(1)
            } else {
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
            if isCameraActive {
                Image(systemName: "camera.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(shelfAccent)
                    .accessibilityLabel("Camera active")
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var expandedContent: some View {
        VStack(spacing: 0) {
            expandedHeader

            VStack(spacing: 12) {
                MusicActivityCard(monitor: musicMonitor, preferences: preferences)

                HStack(spacing: 12) {
                    if viewModel.isMirrorVisible {
                        mirrorTile
                    } else {
                        shelfDropPad
                    }
                    batterySummary
                }

                shelfList
                if preferences.calendarTodayEnabled {
                    calendarSummary
                }
            }
            .padding(14)
        }
    }

    private var shelfDropPad: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: viewModel.isShelfDropTargeted ? "tray.and.arrow.down.fill" : "tray.and.arrow.down")
                .font(.title3.weight(.semibold))
                .foregroundStyle(shelfAccent)
            Text(viewModel.isShelfDropTargeted ? "Release to add" : "Drop Pad")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            Text("Files, links, or text")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.62))
        }
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
        .padding(.horizontal, 13)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(shelfAccent.opacity(viewModel.isShelfDropTargeted ? 0.27 : 0.11))
                .overlay {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(shelfAccent.opacity(viewModel.isShelfDropTargeted ? 0.9 : 0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
        }
        .scaleEffect(viewModel.isShelfDropTargeted ? 1.02 : 1)
        .animation(reduceMotion ? .easeOut(duration: 0.1) : .spring(response: 0.28, dampingFraction: 0.76), value: viewModel.isShelfDropTargeted)
    }

    private var batterySummary: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: batteryMonitor.status.symbolName)
                .font(.title3.weight(.semibold))
                .foregroundStyle(batteryAccent)
            Text(batteryMonitor.status.chargePercentage.map { "\($0)%" } ?? "Battery")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            Text(batteryMonitor.status.isCharging ? "Charging" : "Power status")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.62))
        }
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
        .padding(.horizontal, 13)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(.white.opacity(0.07))
                .overlay {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(.white.opacity(0.13), lineWidth: 0.8)
                }
        }
    }

    private var mirrorTile: some View {
        ZStack(alignment: .bottomLeading) {
            if case .previewing = cameraMonitor.state, let captureSession = cameraMonitor.captureSession {
                CameraPreviewView(captureSession: captureSession)
                    .scaleEffect(x: -1, y: 1)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(alignment: .bottomLeading) {
                        Label("Live mirror", systemImage: "camera.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.46), in: Capsule())
                            .padding(7)
                    }
            } else {
                mirrorStatus
            }
        }
        .frame(maxWidth: .infinity, minHeight: 82)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private var mirrorStatus: some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: mirrorStatusSymbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(shelfAccent)
            Text(mirrorStatusTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            if cameraMonitor.state == .notDetermined {
                Button("Allow Camera", action: cameraMonitor.startMirror)
                    .buttonStyle(.borderless)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(shelfAccent)
            } else {
                Text(mirrorStatusSubtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 13)
    }

    private var shelfList: some View {
        Group {
            if shelfStore.items.isEmpty {
                Label("Your shelf is empty", systemImage: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(maxWidth: .infinity, minHeight: 52)
            } else {
                VStack(spacing: 5) {
                    ForEach(shelfStore.items.suffix(2)) { item in
                        HStack(spacing: 4) {
                            Button {
                                shelfStore.performAction(for: item)
                            } label: {
                            HStack(spacing: 8) {
                                Image(systemName: item.isAvailable ? item.kind.symbolName : "exclamationmark.triangle")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(shelfAccent)
                                    .frame(width: 16)
                                Text(item.title)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                                Text(item.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.52))
                                Image(systemName: item.kind == .text ? "doc.on.doc" : "arrow.up.forward")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(item.isAvailable ? "\(item.kind.actionLabel): \(item.title)" : "Reconnect file: \(item.title)")
                            .disabled(!item.isAvailable)

                            Menu {
                                Button("Share…") {
                                    shelfStore.share(item)
                                }
                                if item.kind == .file {
                                    if item.isAvailable {
                                        Button("Quick Look") {
                                            shelfStore.preview(item)
                                        }
                                        Button("Reveal in Finder") {
                                            shelfStore.reveal(item)
                                        }
                                    } else {
                                        Button("Reconnect File…") {
                                            shelfStore.reconnect(item)
                                        }
                                    }
                                }
                                Divider()
                                Button("Remove from Shelf", role: .destructive) {
                                    shelfStore.remove(item)
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.58))
                            }
                            .menuStyle(.borderlessButton)
                            .accessibilityLabel("Manage \(item.title)")
                        }
                        .opacity(item.isAvailable ? 1 : 0.55)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, minHeight: 27)
                        .background(.white.opacity(0.06), in: Capsule())
                        .onDrag {
                            shelfStore.dragProvider(for: item)
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 52)
            }

            if let message = shelfStore.actionMessage {
                Label(message, systemImage: "checkmark.circle.fill")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(shelfAccent)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.1) : .easeInOut(duration: 0.18), value: shelfStore.actionMessage)
    }

    private var calendarSummary: some View {
        HStack(spacing: 9) {
            Image(systemName: "calendar")
                .foregroundStyle(shelfAccent)
            switch calendarMonitor.accessState {
            case .authorized:
                if let event = calendarMonitor.events.first {
                    Text(event.title).lineLimit(1)
                    Spacer()
                    Text(event.startDate, style: .time).foregroundStyle(.white.opacity(0.56))
                } else {
                    Text("No more events today").foregroundStyle(.white.opacity(0.65))
                    Spacer()
                }
            case .notDetermined:
                Text("Calendar is private until enabled").foregroundStyle(.white.opacity(0.65))
                Spacer()
                Button("Allow Calendar", action: calendarMonitor.requestAccess)
                    .buttonStyle(.borderless).foregroundStyle(shelfAccent)
            case .denied:
                Text("Calendar access is off").foregroundStyle(.white.opacity(0.65))
                Spacer()
            }
        }
        .font(.caption)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, minHeight: 30)
        .background(.white.opacity(0.05), in: Capsule())
    }

    private var expandedHeader: some View {
        HStack {
            Label("NookBar", systemImage: "rectangle.topthird.inset.filled")
                .font(.headline)
                .foregroundStyle(.white)
            Spacer()
            if preferences.cameraMirrorEnabled {
                Button(action: toggleMirror) {
                    Image(systemName: viewModel.isMirrorVisible ? "camera.fill" : "camera")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(viewModel.isMirrorVisible ? shelfAccent : .white.opacity(0.78))
                .accessibilityLabel(viewModel.isMirrorVisible ? "Stop Mirror" : "Open Mirror")
            }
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

    private var shelfDropTargetBinding: Binding<Bool> {
        Binding(
            get: { viewModel.isShelfDropTargeted },
            set: viewModel.updateShelfDropTargeted
        )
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

    private var shelfAccent: Color {
        Color(red: 0.95, green: 0.72, blue: 0.36)
    }

    private var musicAccent: Color {
        Color(red: 0.97, green: 0.37, blue: 0.48)
    }

    private var mirrorStatusSymbol: String {
        switch cameraMonitor.state {
        case .denied:
            "camera.badge.ellipsis"
        case .unavailable, .failed:
            "video.slash"
        default:
            "camera"
        }
    }

    private var mirrorStatusTitle: String {
        switch cameraMonitor.state {
        case .notDetermined:
            "Mirror is private"
        case .requestingAccess:
            "Waiting for access"
        case .ready:
            "Mirror is ready"
        case .starting, .previewing:
            "Starting mirror"
        case .denied:
            "Camera access is off"
        case .unavailable:
            "Camera unavailable"
        case .failed:
            "Couldn’t start mirror"
        }
    }

    private var mirrorStatusSubtitle: String {
        switch cameraMonitor.state {
        case .requestingAccess:
            "Respond to the macOS prompt"
        case .ready:
            "Choose Mirror again to begin"
        case .starting, .previewing:
            "Preparing a local preview"
        case .denied:
            "Enable NookBar in Privacy & Security"
        case .unavailable:
            "Connect a camera, then try again"
        case .failed:
            "Check whether another app is using it"
        case .notDetermined:
            ""
        }
    }

    private func toggleMirror() {
        guard preferences.cameraMirrorEnabled else {
            return
        }

        if viewModel.isMirrorVisible {
            viewModel.hideMirror()
            cameraMonitor.stopMirror()
        } else {
            viewModel.showMirror()
            cameraMonitor.startMirror()
        }
    }

    private var batteryAccent: Color {
        batteryMonitor.status.isCharging ? Color(red: 0.43, green: 0.86, blue: 0.69) : .white
    }

    private var isCameraActive: Bool {
        switch cameraMonitor.state {
        case .requestingAccess, .starting, .previewing:
            true
        case .notDetermined, .ready, .denied, .unavailable, .failed:
            false
        }
    }

    private var showsMusicSneakPeek: Bool {
        preferences.musicSneakPeekEnabled && musicMonitor.isSneakPeekVisible && musicMonitor.snapshot != nil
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
