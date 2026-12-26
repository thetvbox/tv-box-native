import PhotosUI
import SwiftUI
import TVBoxDesignSystem

/// The ways to make a picture that only a real iPhone has: its camera, and Image Playground where Apple Intelligence is on.
struct DevicePictureRows: View {
    @Binding var takingPhoto: Bool
    @Binding var creatingImage: Bool

    var body: some View {
        if SelfieCamera.isAvailable {
            Button { takingPhoto = true } label: {
                SettingsLabel("Take a Photo", symbol: PictureViewConstants.Symbol.camera, tint: .gray)
            }
            .accessibilityIdentifier(AccessibilityID.Picture.camera)
        }
        WithImagePlayground {
            Button { creatingImage = true } label: {
                SettingsLabel("Create an Image", symbol: PictureViewConstants.Symbol.create, tint: .purple)
            }
            .accessibilityIdentifier(AccessibilityID.Picture.create)
        }
    }
}

/// The system's own pages a picture comes from, which UI tests can't answer: the photo picker, the camera, and Image Playground.
struct DevicePicturePages: ViewModifier {
    @Binding var choosingPhoto: Bool
    @Binding var takingPhoto: Bool
    @Binding var creatingImage: Bool
    @Binding var photo: PhotosPickerItem?
    let onPick: (Data?) async -> Void

    func body(content: Content) -> some View {
        content
            .task(id: photo) {
                guard let photo else { return }
                let data = try? await photo.loadTransferable(type: Data.self)
                guard !Task.isCancelled else { return }
                await onPick(data)
                self.photo = nil
            }
            .photosPicker(isPresented: $choosingPhoto, selection: $photo, matching: .images)
            .fullScreenCover(isPresented: $takingPhoto) {
                SelfieCamera { data in Task { await onPick(data) } }
                    .ignoresSafeArea()
            }
            .adaptiveImagePlayground(isPresented: $creatingImage) { url in
                // Read at once, since the system keeps the file only for now.
                let made = try? Data(contentsOf: url)
                Task { await onPick(made) }
            }
    }
}

#Preview {
    @Previewable @State var isOpen = false
    Form { DevicePictureRows(takingPhoto: $isOpen, creatingImage: $isOpen) }
}
