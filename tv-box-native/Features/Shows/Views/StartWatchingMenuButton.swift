import SwiftUI
import TVBoxData

/// Starts a show from its poster's long press, wherever one stands; it isn't offered once the show has been started.
struct StartWatchingMenuButton: View {
    let show: ShowRef
    let library: UserLibrary

    var body: some View {
        if library.canStart(showID: show.id) {
            Button("Start Watching", systemImage: ShowsViewConstants.Symbol.start) {
                Task { await library.startWatching(show) }
            }
        }
    }
}

#Preview {
    Menu("Severance") {
        StartWatchingMenuButton(show: ShowRef(id: 1, name: "Severance", posterPath: nil), library: PreviewSamples.library)
    }
}
