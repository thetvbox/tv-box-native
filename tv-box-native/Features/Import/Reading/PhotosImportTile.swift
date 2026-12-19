import PhotosUI
import SwiftUI
import TVBoxImport

/// The Photos way in: iOS's own photo picker, several screenshots at once, each read for its text.
struct PhotosImportTile: View {
    let onRead: ([ImportInput]) -> Void
    @State private var photos: [PhotosPickerItem] = []

    var body: some View {
        let tile = ImportSourceTile(title: "Photos", systemImage: ImportViewConstants.Symbol.photos)
        PhotosPicker(selection: $photos, maxSelectionCount: ImportViewConstants.mostPhotos, matching: .images) {
            tile
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.photos)
        .task(id: photos) {
            guard !photos.isEmpty else { return }
            var images: [ImportInput] = []
            for item in photos {
                if let data = try? await item.loadTransferable(type: Data.self) { images.append(.image(data)) }
            }
            photos = []
            onRead(images)
        }
    }
}
