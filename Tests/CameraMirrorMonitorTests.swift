import AVFoundation
import Combine
import XCTest
@testable import NookBar

final class CameraMirrorMonitorTests: XCTestCase {
    func testDeniedAccessDoesNotStartPreview() {
        let provider = FakeCameraMirrorProvider(accessState: .denied)
        let monitor = CameraMirrorMonitor(provider: provider)

        monitor.startMirror()

        XCTAssertEqual(monitor.state, .denied)
        XCTAssertEqual(provider.startPreviewCount, 0)
    }

    func testApprovedRequestStartsLocalPreview() {
        let provider = FakeCameraMirrorProvider(
            accessState: .notDetermined,
            requestedAccessState: .authorized,
            startResult: .started(AVCaptureSession())
        )
        let monitor = CameraMirrorMonitor(provider: provider)
        let expectation = expectation(description: "camera preview started")
        let observation = monitor.$state
            .dropFirst()
            .sink { state in
                guard state == .previewing else {
                    return
                }

                XCTAssertEqual(provider.requestAccessCount, 1)
                XCTAssertEqual(provider.startPreviewCount, 1)
                XCTAssertNotNil(monitor.captureSession)
                expectation.fulfill()
            }

        monitor.startMirror()

        withExtendedLifetime(observation) {
            wait(for: [expectation], timeout: 1)
        }
    }

    func testUnavailableCameraIsReportedWithoutPreview() {
        let provider = FakeCameraMirrorProvider(accessState: .authorized, startResult: .unavailable)
        let monitor = CameraMirrorMonitor(provider: provider)
        let expectation = expectation(description: "camera unavailable")
        let observation = monitor.$state
            .dropFirst()
            .sink { state in
                guard state == .unavailable else {
                    return
                }

                XCTAssertNil(monitor.captureSession)
                expectation.fulfill()
            }

        monitor.startMirror()

        withExtendedLifetime(observation) {
            wait(for: [expectation], timeout: 1)
        }
    }

    func testStoppingPreviewReleasesTheSession() {
        let provider = FakeCameraMirrorProvider(accessState: .authorized, startResult: .started(AVCaptureSession()))
        let monitor = CameraMirrorMonitor(provider: provider)
        let expectation = expectation(description: "camera preview stopped")
        var requestedStop = false
        let observation = monitor.$state
            .dropFirst()
            .sink { state in
                if state == .previewing, !requestedStop {
                    requestedStop = true
                    monitor.stopMirror()
                    return
                }

                guard state == .ready, requestedStop else {
                    return
                }

                XCTAssertNil(monitor.captureSession)
                XCTAssertEqual(provider.stopPreviewCount, 1)
                expectation.fulfill()
            }

        monitor.startMirror()

        withExtendedLifetime(observation) {
            wait(for: [expectation], timeout: 1)
        }
    }
}

private final class FakeCameraMirrorProvider: CameraMirrorProviding {
    private(set) var accessStateValue: CameraMirrorAccessState
    let requestedAccessState: CameraMirrorAccessState
    let startResult: CameraPreviewStartResult
    private(set) var requestAccessCount = 0
    private(set) var startPreviewCount = 0
    private(set) var stopPreviewCount = 0

    init(
        accessState: CameraMirrorAccessState,
        requestedAccessState: CameraMirrorAccessState? = nil,
        startResult: CameraPreviewStartResult = .unavailable
    ) {
        accessStateValue = accessState
        self.requestedAccessState = requestedAccessState ?? accessState
        self.startResult = startResult
    }

    func accessState() -> CameraMirrorAccessState {
        accessStateValue
    }

    func requestAccess(completion: @escaping (CameraMirrorAccessState) -> Void) {
        requestAccessCount += 1
        accessStateValue = requestedAccessState
        completion(requestedAccessState)
    }

    func startPreview(completion: @escaping (CameraPreviewStartResult) -> Void) {
        startPreviewCount += 1
        completion(startResult)
    }

    func stopPreview() {
        stopPreviewCount += 1
    }
}
