import AVFoundation
import AppKit
import SwiftUI

struct CameraPreviewView: NSViewRepresentable {
    let captureSession: AVCaptureSession

    func makeNSView(context: Context) -> CameraPreviewHostView {
        CameraPreviewHostView(captureSession: captureSession)
    }

    func updateNSView(_ nsView: CameraPreviewHostView, context: Context) {
        nsView.update(captureSession: captureSession)
    }
}

final class CameraPreviewHostView: NSView {
    private let previewLayer = AVCaptureVideoPreviewLayer()

    init(captureSession: AVCaptureSession) {
        super.init(frame: .zero)
        wantsLayer = true
        previewLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(previewLayer)
        update(captureSession: captureSession)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = bounds
        CATransaction.commit()
    }

    func update(captureSession: AVCaptureSession) {
        guard previewLayer.session !== captureSession else {
            return
        }

        previewLayer.session = captureSession
    }
}
