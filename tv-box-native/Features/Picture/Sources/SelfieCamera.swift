import SwiftUI
import UIKit

/// iOS's own camera, starting on the front one, for a single picture.
struct SelfieCamera: UIViewControllerRepresentable {
    let onTake: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let camera = UIImagePickerController()
        // Asking for a camera the device doesn't have ends the app, so each step checks first.
        if Self.isAvailable { camera.sourceType = .camera }
        if Self.isAvailable, UIImagePickerController.isCameraDeviceAvailable(.front) { camera.cameraDevice = .front }
        camera.delegate = context.coordinator
        return camera
    }

    func updateUIViewController(_ camera: UIImagePickerController, context: Context) {
        context.coordinator.onFinish = { data in
            if let data { onTake(data) }
            dismiss()
        }
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var onFinish: (Data?) -> Void = { _ in }

        func imagePickerController(
            _ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            // As a JPEG it keeps which way up it was taken, which reading it back turns upright.
            onFinish((info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 1))
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}

#Preview {
    SelfieCamera { _ in }
}
