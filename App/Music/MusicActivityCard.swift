import AppKit
import SwiftUI

struct MusicActivityCard: View {
    @ObservedObject var monitor: MusicActivityMonitor
    @ObservedObject var preferences: AppPreferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let snapshot = monitor.snapshot, case .ready = monitor.status {
                playbackCard(snapshot)
            } else {
                availabilityCard
            }
        }
        .frame(maxWidth: .infinity, minHeight: 134)
        .padding(12)
        .background(cardBackground)
        .animation(trackChangeAnimation, value: monitor.snapshot?.trackIdentifier)
    }

    private var availabilityCard: some View {
        HStack(spacing: 12) {
            providerArtwork(for: monitor.status.provider ?? preferences.musicProvider)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 5) {
                Text(availabilityTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(availabilityDetail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    if case .unavailable = monitor.status {
                        Button("Open \(preferences.musicProvider.title)", action: monitor.openPlayer)
                    }
                    Button(connectLabel, action: enableOrReconnect)
                }
                .buttonStyle(.borderless)
                .font(.caption.weight(.semibold))
                .foregroundStyle(musicAccent)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func playbackCard(_ snapshot: MusicPlaybackSnapshot) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .center, spacing: 11) {
                Button(action: monitor.openPlayer) {
                    providerArtwork(for: snapshot.provider, artworkData: snapshot.artworkData)
                        .frame(width: 58, height: 58)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open \(snapshot.provider.title)")

                VStack(alignment: .leading, spacing: 3) {
                    Text(snapshot.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(snapshot.artist.isEmpty ? snapshot.provider.title : snapshot.artist)
                        .font(.caption)
                        .foregroundStyle(musicAccent)
                        .lineLimit(1)
                    if preferences.musicLyricsEnabled, let lyric = lyricPreview(from: snapshot.lyrics) {
                        Text(lyric)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.54))
                            .lineLimit(1)
                    } else if !snapshot.album.isEmpty {
                        Text(snapshot.album)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.48))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                if preferences.musicVisualizerEnabled {
                    MusicVisualizerView(isPlaying: snapshot.isPlaying, tint: musicAccent)
                }
            }

            progressRow(snapshot)
            transportControls(snapshot)
        }
        .id(snapshot.trackIdentifier)
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
        .accessibilityElement(children: .contain)
    }

    private func progressRow(_ snapshot: MusicPlaybackSnapshot) -> some View {
        TimelineView(.periodic(from: .now, by: snapshot.isPlaying && !reduceMotion ? 0.5 : 60)) { context in
            let elapsed = snapshot.elapsedTime(at: context.date)
            VStack(spacing: 2) {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    Capsule()
                        .fill(.white.opacity(0.16))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(musicAccent)
                                .frame(width: width * progress(for: elapsed, duration: snapshot.duration))
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onEnded { value in
                                    guard snapshot.capabilities.contains(.seeking), snapshot.duration > 0 else { return }
                                    let position = min(max(value.location.x / max(width, 1), 0), 1)
                                    monitor.perform(.seek(snapshot.duration * position))
                                }
                        )
                }
                .frame(height: 5)

                HStack {
                    Text(timeString(elapsed))
                    Spacer()
                    Text(timeString(snapshot.duration))
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private func transportControls(_ snapshot: MusicPlaybackSnapshot) -> some View {
        HStack(spacing: 16) {
            controlButton("shuffle", active: snapshot.isShuffled, enabled: snapshot.capabilities.contains(.shuffle)) {
                monitor.perform(.toggleShuffle)
            }
            controlButton("backward.fill", enabled: snapshot.capabilities.contains(.transport)) {
                monitor.perform(.previous)
            }
            controlButton(snapshot.isPlaying ? "pause.fill" : "play.fill", prominent: true, enabled: snapshot.capabilities.contains(.transport)) {
                monitor.perform(.togglePlayback)
            }
            controlButton("forward.fill", enabled: snapshot.capabilities.contains(.transport)) {
                monitor.perform(.next)
            }
            controlButton(snapshot.repeatMode.symbolName, active: snapshot.repeatMode != .off, enabled: snapshot.capabilities.contains(.repeatMode)) {
                monitor.perform(.cycleRepeat)
            }

            if snapshot.capabilities.contains(.favorite) {
                controlButton(snapshot.isFavorite ? "heart.fill" : "heart", active: snapshot.isFavorite) {
                    monitor.perform(.toggleFavorite)
                }
            }

            if snapshot.capabilities.contains(.volume) {
                Menu {
                    Slider(
                        value: Binding(
                            get: { snapshot.volume },
                            set: { monitor.perform(.setVolume($0)) }
                        ),
                        in: 0...1
                    )
                    .frame(width: 120)
                } label: {
                    Image(systemName: snapshot.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.76))
                        .frame(width: 18, height: 24)
                }
                .menuStyle(.borderlessButton)
                .accessibilityLabel("Volume")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func controlButton(
        _ symbol: String,
        active: Bool = false,
        prominent: Bool = false,
        enabled: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(prominent ? .subheadline.weight(.bold) : .caption.weight(.semibold))
                .foregroundStyle(active ? musicAccent : .white.opacity(enabled ? 0.82 : 0.28))
                .frame(width: prominent ? 30 : 20, height: 26)
                .background(prominent ? .white.opacity(0.1) : .clear, in: Capsule())
        }
        .buttonStyle(.borderless)
        .disabled(!enabled)
    }

    private func providerArtwork(for provider: MusicProviderKind, artworkData: Data? = nil) -> some View {
        ZStack(alignment: .bottomTrailing) {
            if let artworkData, let image = NSImage(data: artworkData) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if let bundleIdentifier = provider.bundleIdentifier,
                      let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(9)
            } else {
                Image(systemName: "music.note")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(musicAccent)
            }

            Image(systemName: provider == .appleMusic ? "music.note" : "waveform")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.black.opacity(0.76))
                .padding(4)
                .background(musicAccent, in: Circle())
                .padding(4)
        }
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var availabilityTitle: String {
        switch monitor.status {
        case .disabled:
            "Music activity is off"
        case .connecting:
            "Connecting music"
        case let .ready(provider):
            "\(provider.title) is ready"
        case let .unavailable(provider, failure):
            switch failure {
            case .playerNotRunning:
                "\(provider.title) is not open"
            case .automationDenied:
                "Music control needs approval"
            case .unsupported:
                "\(provider.title) is not connected"
            case .unavailable:
                "Music activity is unavailable"
            }
        }
    }

    private var availabilityDetail: String {
        switch monitor.status {
        case .disabled:
            "Choose a player in Settings, then opt in to a local connection."
        case .connecting:
            "Checking the selected player without starting it."
        case let .ready(provider):
            "Start a track in \(provider.title) to show it here."
        case let .unavailable(_, failure):
            failure.message
        }
    }

    private var connectLabel: String {
        switch monitor.status {
        case .disabled:
            "Enable"
        case .connecting:
            "Checking…"
        case .ready:
            "Refresh"
        case .unavailable:
            "Connect"
        }
    }

    private func enableOrReconnect() {
        preferences.setMusicActivityEnabled(true)
        monitor.refresh()
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.white.opacity(0.075))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.14), lineWidth: 0.8)
            }
    }

    private var musicAccent: Color {
        Color(red: 0.97, green: 0.37, blue: 0.48)
    }

    private var trackChangeAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.34, dampingFraction: 0.82)
    }

    private func progress(for elapsed: TimeInterval, duration: TimeInterval) -> CGFloat {
        guard duration > 0 else { return 0 }
        return min(max(elapsed / duration, 0), 1)
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let minutes = Int(interval) / 60
        let seconds = Int(interval) % 60
        return "\(minutes):\(String(format: "%02d", seconds))"
    }

    private func lyricPreview(from lyrics: String?) -> String? {
        lyrics?
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
    }
}
