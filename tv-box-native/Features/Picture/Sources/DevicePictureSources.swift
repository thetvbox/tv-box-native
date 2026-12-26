import PhotosUI
import SwiftUI
import TVBoxDesignSystem

/// The system's own pages a picture comes from, one open at a time.
enum DevicePicturePage {
    case photos, camera, playground
}

/// The ways to make a picture that only a real iPhone has: its camera, and Image Playground where Apple Intelligence is on.
struct DevicePictureRows: View {
    @Binding var page: DevicePicturePage?

    var body: some View {
        if SelfieCamera.isAvailable {
            Button { page = .camera } label: {
                SettingsLabel("Take a Photo", symbol: PictureViewConstants.Symbol.camera, tint: .gray)
            }
            .accessibilityIdentifier(AccessibilityID.Picture.camera)
        }
        WithImagePlayground {
            Button { page = .playground } label: {
                SettingsLabel("Create an Image", symbol: PictureViewConstants.Symbol.create, tint: .purple)
            }
            .accessibilityIdentifier(AccessibilityID.Picture.create)
        }
    }
}

/// Opens those pages, which UI tests can't answer, and hands back the picture each one gives.
struct DevicePicturePages: ViewModifier {
    @Binding var page: DevicePicturePage?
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
            .photosPicker(isPresented: isOpen(.photos), selection: $photo, matching: .images)
            .fullScreenCover(isPresented: isOpen(.camera)) {
                SelfieCamera { data in Task { await onPick(data) } }
                    .ignoresSafeArea()
            }
            .adaptiveImagePlayground(isPresented: isOpen(.playground)) { url in
                // Read at once, since the system keeps the file only for now.
                let made = try? Data(contentsOf: url)
                Task { await onPick(made) }
            }
    }

    private func isOpen(_ kind: DevicePicturePage) -> Binding<Bool> {
        Binding { page == kind } set: { isOpen in
            if isOpen { page = kind } else if page == kind { page = nil }
        }
    }
}

#Preview {
    @Previewable @State var page: DevicePicturePage?
    Form { DevicePictureRows(page: $page) }
}
