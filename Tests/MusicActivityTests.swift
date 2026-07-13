import Combine
import XCTest
@testable import NookBar

final class MusicActivityTests: XCTestCase {
    func testProviderStorageFallsBackToAppleMusic() {
        XCTAssertEqual(MusicProviderKind(storageValue: "spotify"), .spotify)
        XCTAssertEqual(MusicProviderKind(storageValue: "unsupported"), .appleMusic)
    }

    func testSnapshotProjectsElapsedPlaybackTimeWithoutExceedingDuration() {
        let start = Date(timeIntervalSinceReferenceDate: 100)
        let snapshot = makeSnapshot(elapsedTime: 170, duration: 180, isPlaying: true, updatedAt: start)

        XCTAssertEqual(snapshot.elapsedTime(at: start.addingTimeInterval(4)), 174)
        XCTAssertEqual(snapshot.elapsedTime(at: start.addingTimeInterval(30)), 180)
    }

    func testPausedSnapshotDoesNotAdvanceItsElapsedTime() {
        let snapshot = makeSnapshot(elapsedTime: 42, duration: 180, isPlaying: false, updatedAt: .distantPast)

        XCTAssertEqual(snapshot.elapsedTime(at: Date()), 42)
    }

    func testConnectionMonitorPublishesPlaybackFromItsSelectedProvider() {
        let provider = TestMusicProvider(update: .playback(makeSnapshot()))
        let monitor = MusicActivityMonitor { _ in provider }
        let playbackExpectation = expectation(description: "publishes playback")
        let observation = monitor.$snapshot
            .dropFirst()
            .sink { snapshot in
                guard snapshot?.title == "Midnight Window" else { return }
                playbackExpectation.fulfill()
            }

        monitor.activate(providerKind: .appleMusic)
        wait(for: [playbackExpectation], timeout: 1)
        XCTAssertEqual(monitor.status, .ready(.appleMusic))
        monitor.deactivate()
        _ = observation
    }

    func testActionsAreCapabilityGated() {
        let transportOnly: MusicCapabilities = [.transport]

        XCTAssertTrue(MusicActivityAction.next.isSupported(by: transportOnly))
        XCTAssertFalse(MusicActivityAction.toggleFavorite.isSupported(by: transportOnly))
        XCTAssertFalse(MusicActivityAction.setVolume(0.4).isSupported(by: transportOnly))
    }

    func testYouTubeMusicRemainsAnExplicitUnsupportedProvider() {
        let provider = MusicActivityProviderFactory.make(.youTubeMusic)

        XCTAssertEqual(provider.fetchUpdate(), .unavailable(.unsupported))
        XCTAssertEqual(provider.perform(.togglePlayback), .unsupported)
    }

    private func makeSnapshot(
        elapsedTime: TimeInterval = 10,
        duration: TimeInterval = 180,
        isPlaying: Bool = true,
        updatedAt: Date = Date(),
        capabilities: MusicCapabilities = [.transport, .seeking]
    ) -> MusicPlaybackSnapshot {
        MusicPlaybackSnapshot(
            provider: .appleMusic,
            title: "Midnight Window",
            artist: "Nook Test",
            album: "Small Signals",
            artworkData: nil,
            isPlaying: isPlaying,
            elapsedTime: elapsedTime,
            duration: duration,
            playbackRate: 1,
            updatedAt: updatedAt,
            capabilities: capabilities,
            isShuffled: false,
            repeatMode: .off,
            volume: 0.5,
            isFavorite: false,
            lyrics: nil
        )
    }
}

private final class TestMusicProvider: MusicActivityProviding {
    let provider: MusicProviderKind = .appleMusic
    let update: MusicProviderUpdate

    init(update: MusicProviderUpdate) {
        self.update = update
    }

    func fetchUpdate() -> MusicProviderUpdate {
        update
    }

    func perform(_ action: MusicActivityAction) -> MusicProviderFailure? {
        return nil
    }

    func openPlayer() {}
}
