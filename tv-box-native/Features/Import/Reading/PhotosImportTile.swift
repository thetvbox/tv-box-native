import PhotosUI
import SwiftUI
import TVBoxData
import TVBoxImport

/// The Photos way in: iOS's own photo picker, several screenshots at once, each read for its text.
struct PhotosImportTile: View {
    let onRead: ([ImportInput]) -> Void
    @State private var photos: [PhotosPickerItem] = []

    var body: some View {
        let isLoading = !photos.isEmpty
        let tile = ImportSourceTile(title: "Photos", systemImage: ImportViewConstants.Symbol.photos)
        PhotosPicker(selection: $photos, maxSelectionCount: ImportViewConstants.mostPhotos, matching: .images) {
            tile
                .opacity(isLoading ? 0 : 1)
                .overlay { if isLoading { ProgressView().accessibilityLabel(Text("Loading Photos")) } }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.photos)
        .task(id: photos) {
            guard !photos.isEmpty else { return }
            let picked = photos
            let loaded = await boundedResults(for: picked) { try? await $0.loadTransferable(type: Data.self) }
            // Picked again while these loaded, the newer ones are the ones to read.
            guard !Task.isCancelled else { return }
            photos = []
            onRead(picked.compactMap { loaded[$0] }.map(ImportInput.image))
        }
    }
}

#Preview {
    PhotosImportTile { _ in }
}
