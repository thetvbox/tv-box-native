import AVFoundation
import SwiftUI
import UIKit

/// What the camera sees, filling the page and level however the device is held.
struct CameraPreview: UIViewRepresentable {
    let source: CameraSource

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.show(source)
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        private var rotation: AVCaptureDevice.RotationCoordinator?
        private var watching: NSKeyValueObservation?

        override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        func show(_ source: CameraSource) {
            guard let preview = layer as? AVCaptureVideoPreviewLayer else { return }
            source.show(on: preview)
            preview.videoGravity = .resizeAspectFill
            guard let device = AVCaptureDevice.default(for: .video) else { return }
            let rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: preview)
            self.rotation = rotation
            watching = rotation.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak self] turned, _ in
                let angle = turned.videoRotationAngleForHorizonLevelPreview
                Task { @MainActor [weak self] in self?.turn(to: angle) }
            }
        }

        private func turn(to angle: CGFloat) {
            guard let connection = (layer as? AVCaptureVideoPreviewLayer)?.connection,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }
}

#Preview {
    CameraPreview(source: CameraSource())
}
