import AVFoundation
import Combine
import Foundation

enum CameraMirrorAccessState: Equatable {
    case notDetermined
    case authorized
    case denied
}

enum CameraMirrorState: Equatable {
    case notDetermined
    case requestingAccess
    case ready
    case starting
    case previewing
    case denied
    case unavailable
    case failed
}

enum CameraPreviewStartResult {
    case started(AVCaptureSession)
    case unavailable
    case failed
}

protocol CameraMirrorProviding: AnyObject {
    func accessState() -> CameraMirrorAccessState
    func requestAccess(completion: @escaping (CameraMirrorAccessState) -> Void)
    func startPreview(completion: @escaping (CameraPreviewStartResult) -> Void)
    func stopPreview()
}

final class CameraMirrorMonitor: ObservableObject {
    @Published private(set) var state: CameraMirrorState
    @Published private(set) var captureSession: AVCaptureSession?

    private let provider: CameraMirrorProviding
    private var wantsPreview = false

    init(provider: CameraMirrorProviding = SystemCameraMirrorProvider()) {
        self.provider = provider
        state = Self.state(for: provider.accessState())
    }

    func refresh() {
        guard captureSession == nil else {
            state = .previewing
            return
        }

        state = Self.state(for: provider.accessState())
    }

    func startMirror() {
        wantsPreview = true

        switch provider.accessState() {
        case .authorized:
            startPreview()
        case .notDetermined:
            state = .requestingAccess
            provider.requestAccess { [weak self] accessState in
                DispatchQueue.main.async {
                    guard let self, self.wantsPreview else {
                        return
                    }

                    guard accessState == .authorized else {
                        self.state = Self.state(for: accessState)
                        return
                    }

                    self.startPreview()
                }
            }
        case .denied:
            state = .denied
        }
    }

    func stopMirror() {
        wantsPreview = false
        provider.stopPreview()
        captureSession = nil
        state = Self.state(for: provider.accessState())
    }

    private func startPreview() {
        guard captureSession == nil else {
            state = .previewing
            return
        }

        state = .starting
        provider.startPreview { [weak self] result in
            DispatchQueue.main.async {
                guard let self else {
                    return
                }

                guard self.wantsPreview else {
                    self.provider.stopPreview()
                    return
                }

                switch result {
                case let .started(session):
                    self.captureSession = session
                    self.state = .previewing
                case .unavailable:
                    self.captureSession = nil
                    self.state = .unavailable
                case .failed:
                    self.captureSession = nil
                    self.state = .failed
                }
            }
        }
    }

    private static func state(for accessState: CameraMirrorAccessState) -> CameraMirrorState {
        switch accessState {
        case .notDetermined:
            .notDetermined
        case .authorized:
            .ready
        case .denied:
            .denied
        }
    }
}

private final class SystemCameraMirrorProvider: CameraMirrorProviding {
    private let sessionQueue = DispatchQueue(label: "com.gellasangamesh.nookbar.camera", qos: .userInitiated)
    private var captureSession: AVCaptureSession?

    func accessState() -> CameraMirrorAccessState {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            .authorized
        case .notDetermined:
            .notDetermined
        case .denied, .restricted:
            .denied
        @unknown default:
            .denied
        }
    }

    func requestAccess(completion: @escaping (CameraMirrorAccessState) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            completion(granted ? .authorized : self?.accessState() ?? .denied)
        }
    }

    func startPreview(completion: @escaping (CameraPreviewStartResult) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self else {
                completion(.failed)
                return
            }

            if let captureSession = self.captureSession {
                if !captureSession.isRunning {
                    captureSession.startRunning()
                }
                completion(.started(captureSession))
                return
            }

            guard self.accessState() == .authorized,
                  let device = AVCaptureDevice.default(for: .video) else {
                completion(.unavailable)
                return
            }

            let captureSession = AVCaptureSession()
            captureSession.beginConfiguration()

            do {
                let input = try AVCaptureDeviceInput(device: device)
                guard captureSession.canAddInput(input) else {
                    captureSession.commitConfiguration()
                    completion(.failed)
                    return
                }

                captureSession.addInput(input)
                captureSession.sessionPreset = .medium
                captureSession.commitConfiguration()
                self.captureSession = captureSession
                captureSession.startRunning()
                completion(.started(captureSession))
            } catch {
                captureSession.commitConfiguration()
                completion(.failed)
            }
        }
    }

    func stopPreview() {
        sessionQueue.async { [weak self] in
            guard let self, let captureSession = self.captureSession else {
                return
            }

            if captureSession.isRunning {
                captureSession.stopRunning()
            }
            self.captureSession = nil
        }
    }
}
