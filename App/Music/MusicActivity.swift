import AppKit
import Combine
import Foundation

enum MusicProviderKind: String, CaseIterable, Identifiable {
    case appleMusic
    case spotify
    case youTubeMusic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appleMusic:
            "Apple Music"
        case .spotify:
            "Spotify"
        case .youTubeMusic:
            "YouTube Music"
        }
    }

    var bundleIdentifier: String? {
        switch self {
        case .appleMusic:
            "com.apple.Music"
        case .spotify:
            "com.spotify.client"
        case .youTubeMusic:
            nil
        }
    }

    var storageValue: String { rawValue }

    init(storageValue: String?) {
        self = Self(rawValue: storageValue ?? "") ?? .appleMusic
    }
}

struct MusicCapabilities: OptionSet, Equatable {
    let rawValue: Int

    static let transport = Self(rawValue: 1 << 0)
    static let seeking = Self(rawValue: 1 << 1)
    static let shuffle = Self(rawValue: 1 << 2)
    static let repeatMode = Self(rawValue: 1 << 3)
    static let volume = Self(rawValue: 1 << 4)
    static let favorite = Self(rawValue: 1 << 5)
}

enum MusicRepeatMode: Int, Equatable {
    case off
    case all
    case one

    var symbolName: String {
        self == .one ? "repeat.1" : "repeat"
    }
}

enum MusicActivityAction: Equatable {
    case togglePlayback
    case previous
    case next
    case seek(TimeInterval)
    case toggleShuffle
    case cycleRepeat
    case setVolume(Double)
    case toggleFavorite

    func isSupported(by capabilities: MusicCapabilities) -> Bool {
        switch self {
        case .togglePlayback, .previous, .next:
            capabilities.contains(.transport)
        case .seek:
            capabilities.contains(.seeking)
        case .toggleShuffle:
            capabilities.contains(.shuffle)
        case .cycleRepeat:
            capabilities.contains(.repeatMode)
        case .setVolume:
            capabilities.contains(.volume)
        case .toggleFavorite:
            capabilities.contains(.favorite)
        }
    }
}

struct MusicPlaybackSnapshot: Equatable {
    let provider: MusicProviderKind
    let title: String
    let artist: String
    let album: String
    let artworkData: Data?
    let isPlaying: Bool
    let elapsedTime: TimeInterval
    let duration: TimeInterval
    let playbackRate: Double
    let updatedAt: Date
    let capabilities: MusicCapabilities
    let isShuffled: Bool
    let repeatMode: MusicRepeatMode
    let volume: Double
    let isFavorite: Bool
    let lyrics: String?

    var trackIdentifier: String {
        "\(provider.rawValue)|\(title)|\(artist)|\(album)"
    }

    func elapsedTime(at date: Date) -> TimeInterval {
        guard isPlaying else {
            return min(max(elapsedTime, 0), duration)
        }

        let progressed = elapsedTime + max(0, date.timeIntervalSince(updatedAt)) * playbackRate
        return min(max(progressed, 0), duration)
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(max(elapsedTime / duration, 0), 1)
    }
}

enum MusicProviderFailure: Equatable {
    case playerNotRunning
    case automationDenied
    case unsupported
    case unavailable

    var message: String {
        switch self {
        case .playerNotRunning:
            "Open the player, then connect it here."
        case .automationDenied:
            "Allow NookBar to control this player in macOS Privacy & Security."
        case .unsupported:
            "This provider is not available for direct control yet."
        case .unavailable:
            "Music activity is temporarily unavailable."
        }
    }
}

enum MusicConnectionStatus: Equatable {
    case disabled
    case connecting(MusicProviderKind)
    case ready(MusicProviderKind)
    case unavailable(MusicProviderKind, MusicProviderFailure)

    var provider: MusicProviderKind? {
        switch self {
        case .disabled:
            nil
        case let .connecting(provider), let .ready(provider), let .unavailable(provider, _):
            provider
        }
    }
}

enum MusicProviderUpdate: Equatable {
    case playback(MusicPlaybackSnapshot)
    case ready
    case unavailable(MusicProviderFailure)
}

protocol MusicActivityProviding: AnyObject {
    var provider: MusicProviderKind { get }
    func fetchUpdate() -> MusicProviderUpdate
    func perform(_ action: MusicActivityAction) -> MusicProviderFailure?
    func openPlayer()
}

final class MusicActivityMonitor: ObservableObject {
    @Published private(set) var status: MusicConnectionStatus = .disabled
    @Published private(set) var snapshot: MusicPlaybackSnapshot?
    @Published private(set) var isSneakPeekVisible = false

    private let providerFactory: (MusicProviderKind) -> MusicActivityProviding
    private let pollingQueue = DispatchQueue(label: "com.gellasangamesh.nookbar.music", qos: .userInitiated)
    private var provider: MusicActivityProviding?
    private var refreshTimer: Timer?
    private var sneakPeekDismissal: DispatchWorkItem?
    private var previousTrackIdentifier: String?

    init(providerFactory: @escaping (MusicProviderKind) -> MusicActivityProviding = MusicActivityProviderFactory.make) {
        self.providerFactory = providerFactory
    }

    func activate(providerKind: MusicProviderKind) {
        if provider?.provider != providerKind {
            deactivate(clearSnapshot: true)
            provider = providerFactory(providerKind)
        }

        status = .connecting(providerKind)
        startPolling()
        refresh()
    }

    func deactivate(clearSnapshot: Bool = true) {
        refreshTimer?.invalidate()
        refreshTimer = nil
        sneakPeekDismissal?.cancel()
        sneakPeekDismissal = nil
        isSneakPeekVisible = false
        provider = nil
        status = .disabled

        if clearSnapshot {
            snapshot = nil
            previousTrackIdentifier = nil
        }
    }

    func refresh() {
        guard let provider else { return }

        pollingQueue.async { [weak self, provider] in
            let update = provider.fetchUpdate()
            DispatchQueue.main.async { [weak self] in
                self?.apply(update, from: provider.provider)
            }
        }
    }

    func perform(_ action: MusicActivityAction) {
        guard let provider else { return }
        guard action.isSupported(by: snapshot?.capabilities ?? []) else { return }

        pollingQueue.async { [weak self, provider] in
            let failure = provider.perform(action)
            DispatchQueue.main.async { [weak self] in
                if let failure {
                    self?.status = .unavailable(provider.provider, failure)
                }
                self?.refresh()
            }
        }
    }

    func openPlayer() {
        provider?.openPlayer()
    }

    func revealSneakPeek() {
        isSneakPeekVisible = true
        sneakPeekDismissal?.cancel()

        let dismissal = DispatchWorkItem { [weak self] in
            self?.isSneakPeekVisible = false
        }
        sneakPeekDismissal = dismissal
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: dismissal)
    }

    private func startPolling() {
        guard refreshTimer == nil else { return }

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    private func apply(_ update: MusicProviderUpdate, from provider: MusicProviderKind) {
        switch update {
        case let .playback(snapshot):
            let changedTrack = previousTrackIdentifier != nil && previousTrackIdentifier != snapshot.trackIdentifier
            previousTrackIdentifier = snapshot.trackIdentifier
            self.snapshot = snapshot
            status = .ready(provider)

            if changedTrack && snapshot.isPlaying {
                revealSneakPeek()
            }
        case .ready:
            snapshot = nil
            status = .ready(provider)
        case let .unavailable(failure):
            snapshot = nil
            status = .unavailable(provider, failure)
        }
    }

}

enum MusicActivityProviderFactory {
    static func make(_ provider: MusicProviderKind) -> MusicActivityProviding {
        switch provider {
        case .appleMusic:
            AppleMusicActivityProvider()
        case .spotify:
            SpotifyActivityProvider()
        case .youTubeMusic:
            YouTubeMusicActivityProvider()
        }
    }
}

private protocol AppleScriptMusicProvider: MusicActivityProviding {
    var playbackCapabilities: MusicCapabilities { get }
    func playbackScript() -> String
    func actionScript(for action: MusicActivityAction) -> String?
}

private extension AppleScriptMusicProvider {
    func fetchUpdate() -> MusicProviderUpdate {
        guard isApplicationRunning else {
            return .unavailable(.playerNotRunning)
        }

        guard let result = execute(playbackScript()) else {
            return .unavailable(.automationDenied)
        }

        guard result.numberOfItems >= 13 else {
            return .unavailable(.unavailable)
        }

        let hasTrack = result.atIndex(1)?.booleanValue ?? false
        guard hasTrack else {
            return .ready
        }

        let title = result.atIndex(2)?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Untitled"
        let artist = result.atIndex(3)?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Unknown artist"
        let album = result.atIndex(4)?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let elapsedTime = max(0, result.atIndex(5)?.doubleValue ?? 0)
        let duration = max(0, result.atIndex(6)?.doubleValue ?? 0)
        let isPlaying = result.atIndex(7)?.booleanValue ?? false
        let isShuffled = result.atIndex(8)?.booleanValue ?? false
        let repeatMode = MusicRepeatMode(rawValue: Int(result.atIndex(9)?.int32Value ?? 0)) ?? .off
        let volume = min(max(result.atIndex(10)?.doubleValue ?? 0.5, 0), 1)
        let isFavorite = result.atIndex(11)?.booleanValue ?? false
        let artworkData = result.atIndex(12)?.data
        let lyrics = result.atIndex(13)?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines)

        return .playback(
            MusicPlaybackSnapshot(
                provider: provider,
                title: title.isEmpty ? "Untitled" : title,
                artist: artist.isEmpty ? "Unknown artist" : artist,
                album: album,
                artworkData: artworkData?.isEmpty == false ? artworkData : nil,
                isPlaying: isPlaying,
                elapsedTime: elapsedTime,
                duration: duration,
                playbackRate: 1,
                updatedAt: Date(),
                capabilities: playbackCapabilities,
                isShuffled: isShuffled,
                repeatMode: repeatMode,
                volume: volume,
                isFavorite: isFavorite,
                lyrics: lyrics?.isEmpty == false ? lyrics : nil
            )
        )
    }

    func perform(_ action: MusicActivityAction) -> MusicProviderFailure? {
        guard isApplicationRunning else { return .playerNotRunning }
        guard let script = actionScript(for: action) else { return .unsupported }
        return execute(script) == nil ? .automationDenied : nil
    }

    func openPlayer() {
        guard let bundleIdentifier = provider.bundleIdentifier,
              let applicationURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            return
        }

        NSWorkspace.shared.openApplication(at: applicationURL, configuration: .init()) { _, _ in }
    }

    private var isApplicationRunning: Bool {
        guard let bundleIdentifier = provider.bundleIdentifier else { return false }
        return !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
    }

    private func execute(_ source: String) -> NSAppleEventDescriptor? {
        var error: NSDictionary?
        return NSAppleScript(source: source)?.executeAndReturnError(&error)
    }
}

private final class AppleMusicActivityProvider: AppleScriptMusicProvider {
    let provider: MusicProviderKind = .appleMusic
    let playbackCapabilities: MusicCapabilities = [.transport, .seeking, .shuffle, .repeatMode, .volume, .favorite]

    func playbackScript() -> String {
        """
        tell application id "com.apple.Music"
            try
                set currentTrack to current track
                set trackArtwork to ""
                try
                    set trackArtwork to data of artwork 1 of currentTrack
                end try
                set trackLyrics to ""
                try
                    set trackLyrics to lyrics of currentTrack
                end try
                set repeatValue to 0
                if song repeat is all then set repeatValue to 1
                if song repeat is one then set repeatValue to 2
                return {true, name of currentTrack, artist of currentTrack, album of currentTrack, player position, duration of currentTrack, player state is playing, shuffle enabled, repeatValue, (sound volume / 100), favorited of currentTrack, trackArtwork, trackLyrics}
            on error
                return {false, "", "", "", 0, 0, false, false, 0, 0.5, false, "", ""}
            end try
        end tell
        """
    }

    func actionScript(for action: MusicActivityAction) -> String? {
        switch action {
        case .togglePlayback:
            command("playpause")
        case .previous:
            command("previous track")
        case .next:
            command("next track")
        case let .seek(time):
            command("set player position to \(max(0, time))")
        case .toggleShuffle:
            command("set shuffle enabled to not shuffle enabled")
        case .cycleRepeat:
            """
            tell application id "com.apple.Music"
                if song repeat is off then
                    set song repeat to all
                else if song repeat is all then
                    set song repeat to one
                else
                    set song repeat to off
                end if
            end tell
            """
        case let .setVolume(level):
            command("set sound volume to \(Int(min(max(level, 0), 1) * 100))")
        case .toggleFavorite:
            command("set favorited of current track to not favorited of current track")
        }
    }

    private func command(_ command: String) -> String {
        "tell application id \"com.apple.Music\" to \(command)"
    }
}

private final class SpotifyActivityProvider: AppleScriptMusicProvider {
    let provider: MusicProviderKind = .spotify
    let playbackCapabilities: MusicCapabilities = [.transport, .seeking, .shuffle, .repeatMode, .volume]

    func playbackScript() -> String {
        """
        tell application id "com.spotify.client"
            try
                set currentTrack to current track
                return {true, name of currentTrack, artist of currentTrack, album of currentTrack, player position, (duration of currentTrack / 1000), player state is playing, shuffling, repeating, (sound volume / 100), false, "", ""}
            on error
                return {false, "", "", "", 0, 0, false, false, 0, 0.5, false, "", ""}
            end try
        end tell
        """
    }

    func actionScript(for action: MusicActivityAction) -> String? {
        switch action {
        case .togglePlayback:
            command("playpause")
        case .previous:
            command("previous track")
        case .next:
            command("next track")
        case let .seek(time):
            command("set player position to \(max(0, time))")
        case .toggleShuffle:
            command("set shuffling to not shuffling")
        case .cycleRepeat:
            command("set repeating to not repeating")
        case let .setVolume(level):
            command("set sound volume to \(Int(min(max(level, 0), 1) * 100))")
        case .toggleFavorite:
            nil
        }
    }

    private func command(_ command: String) -> String {
        "tell application id \"com.spotify.client\" to \(command)"
    }
}

private final class YouTubeMusicActivityProvider: MusicActivityProviding {
    let provider: MusicProviderKind = .youTubeMusic

    func fetchUpdate() -> MusicProviderUpdate {
        .unavailable(.unsupported)
    }

    func perform(_ action: MusicActivityAction) -> MusicProviderFailure? {
        .unsupported
    }

    func openPlayer() {
        guard let url = URL(string: "https://music.youtube.com") else { return }
        NSWorkspace.shared.open(url)
    }
}
