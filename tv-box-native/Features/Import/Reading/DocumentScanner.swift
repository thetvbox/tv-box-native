import SwiftUI
import UIKit
import VisionKit

extension View {
    /// iOS's own document camera over the whole screen, handing back each page it scanned.
    func documentScanner(isPresented: Binding<Bool>, onScan: @escaping ([Data]) -> Void) -> some View {
        fullScreenCover(isPresented: isPresented) {
            DocumentScanner(onScan: onScan)
                .ignoresSafeArea()
        }
    }
}

/// The camera, for a poster or a list, shown only where the device has a document camera.
struct ScanImportTile: View {
    let onScan: () -> Void

    var body: some View {
        if DocumentScanner.isAvailable {
            Button(action: onScan) {
                ImportSourceTile(title: "Camera", systemImage: ImportViewConstants.Symbol.scan)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(AccessibilityID.ImportHistory.scan)
        }
    }
}

/// iOS's own document camera, which finds a poster's or a page's edges and straightens it; each one comes back as a picture to read.
struct DocumentScanner: UIViewControllerRepresentable {
    /// False where the device has no document camera, such as the Simulator.
    static var isAvailable: Bool {
        VNDocumentCameraViewController.isSupported
    }

    let onScan: ([Data]) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let camera = VNDocumentCameraViewController()
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(scanner: self)
    }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        private let scanner: DocumentScanner

        init(scanner: DocumentScanner) {
            self.scanner = scanner
        }

        func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let pages = (0 ..< scan.pageCount).map(scan.imageOfPage)
            let onScan = scanner.onScan
            scanner.dismiss()
            Task { onScan(await Self.encoded(pages)) }
        }

        /// The pages as pictures to read, encoded away from the main thread so the camera closes at once.
        @concurrent private nonisolated static func encoded(_ pages: [UIImage]) async -> [Data] {
            pages.compactMap { $0.jpegData(compressionQuality: ImportViewConstants.Reading.scanQuality) }
        }

        func documentCameraViewControllerDidCancel(_ camera: VNDocumentCameraViewController) {
            scanner.dismiss()
        }

        func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFailWithError error: any Error) {
            scanner.dismiss()
        }
    }
}

#Preview {
    ScanImportTile {}
}
