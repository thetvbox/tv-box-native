import AVFoundation
import CoreImage
import Synchronization
import TVBoxImport
import UIKit

/// The back camera, running while its page is open, with the newest frame kept for reading.
actor LiveCamera: CameraFeed {
    /// False where there is no camera, such as the Simulator.
    static var isAvailable: Bool { AVCaptureDevice.default(for: .video) != nil }

    nonisolated let source = CameraSource()
    private let queue = DispatchSerialQueue(label: SearchViewConstants.Camera.queueLabel)
    private let newest = NewestFrame()
    private let context = CIContext()
    private var device: AVCaptureDevice?
    private var rotation: AVCaptureDevice.RotationCoordinator?

    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var session: AVCaptureSession { source.session }

    /// Asks for the camera the first time, then starts it; false when the member said no.
    func start() async -> Bool {
        guard await AVCaptureDevice.requestAccess(for: .video) else { return false }
        if device == nil { setUp() }
        if !session.isRunning { session.startRunning() }
        return device != nil
    }

    func stop() {
        setLight(false)
        if session.isRunning { session.stopRunning() }
    }

    var hasLight: Bool { device?.hasTorch ?? false }

    func setLight(_ isOn: Bool) {
        guard let device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
        device.torchMode = isOn ? .on : .off
        device.unlockForConfiguration()
    }

    /// The newest frame, upright, as a picture to read.
    func frame() async -> Data? {
        guard let buffer = newest.buffer else { return nil }
        let image = CIImage(cvPixelBuffer: buffer).oriented(orientation)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let quality = CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String)
        return context.jpegRepresentation(of: image, colorSpace: space, options: [quality: SearchViewConstants.Camera.pictureQuality])
    }

    private func setUp() {
        guard let camera = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: camera) else { return }
        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(newest, queue: queue)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .high
        guard session.canAddInput(input), session.canAddOutput(output) else { return }
        session.addInput(input)
        session.addOutput(output)
        device = camera
        rotation = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: nil)
    }

    /// Which way up the sensor's picture is while the device is held as it is now.
    private var orientation: CGImagePropertyOrientation {
        switch rotation?.videoRotationAngleForHorizonLevelCapture ?? CameraAngle.upright {
        case CameraAngle.upright: .right
        case CameraAngle.upsideDown: .left
        case CameraAngle.flipped: .down
        default: .up
        }
    }
}

/// The running camera, handed to the preview; only the camera itself changes it, on its own queue.
nonisolated struct CameraSource: @unchecked Sendable {
    fileprivate let session = AVCaptureSession()

    @MainActor
    func show(on layer: AVCaptureVideoPreviewLayer) {
        layer.session = session
    }
}

/// How far the sensor's picture is turned for each way of holding the device, in degrees.
private nonisolated enum CameraAngle {
    static let upright: CGFloat = 90
    static let flipped: CGFloat = 180
    static let upsideDown: CGFloat = 270
}

/// Keeps only the latest frame, so reading one never holds the camera up.
private nonisolated final class NewestFrame: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, Sendable {
    /// A pixel buffer nothing writes to again once the camera has handed it over.
    private struct Frame: @unchecked Sendable {
        let buffer: CVPixelBuffer
    }

    private let latest = Mutex<Frame?>(nil)

    var buffer: CVPixelBuffer? { latest.withLock { $0 }?.buffer }

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
        let frame = Frame(buffer: buffer)
        latest.withLock { $0 = frame }
    }
}
