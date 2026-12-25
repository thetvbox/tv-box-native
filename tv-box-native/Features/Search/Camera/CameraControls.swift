import PhotosUI
import SwiftUI
import TVBoxDesignSystem

/// Picks a photo of a poster to find its show, beside the shutter as in the Camera app.
struct CameraPhotosButton: View {
    let onPick: (Data) async -> Void
    @State private var photo: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $photo, matching: .images) {
            Label("Choose a Photo", systemImage: SearchViewConstants.Symbol.photos)
                .labelStyle(.iconOnly)
                .font(.title3)
                .frame(width: SearchViewConstants.Camera.sideButtonSize, height: SearchViewConstants.Camera.sideButtonSize)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .adaptiveGlass(in: .circle)
        .accessibilityIdentifier(AccessibilityID.Search.cameraPhotos)
        .onChange(of: photo) { _, picked in
            guard let picked else { return }
            photo = nil
            // Outlives this button, which leaves the page while the photo is read.
            Task {
                if let data = try? await picked.loadTransferable(type: Data.self) { await onPick(data) }
            }
        }
    }
}

/// The phone's light, for a poster in the dark.
struct CameraLightButton: View {
    let camera: SearchCamera

    var body: some View {
        Button("Light", systemImage: camera.isLit ? SearchViewConstants.Symbol.lightOn : SearchViewConstants.Symbol.lightOff) {
            camera.toggleLight()
        }
        .accessibilityValue(camera.isLit ? Text("On") : Text("Off"))
        .accessibilityIdentifier(AccessibilityID.Search.cameraLight)
    }
}

/// Shown when the camera isn't allowed, with the way to allow it.
struct CameraOffView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Camera Is Off", systemImage: SearchViewConstants.Symbol.noCamera)
        } description: {
            Text("Turn it on for TV Box in Settings, or choose a photo of a poster below.")
        } actions: {
            if let settings = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: settings)
                    .prominentActionStyle()
                    .tint(Palette.prominentFill)
            }
        }
    }
}

#Preview {
    VStack {
        CameraOffView()
        HStack {
            CameraPhotosButton { _ in }
            CameraLightButton(camera: SearchCamera())
        }
    }
}
