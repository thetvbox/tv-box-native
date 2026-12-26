import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// What a long press on a search result offers, like the TV app's: start the show, save it for later or take it off, and share it.
struct SearchPosterMenu: View {
    let show: TmdbShowSummary
    let library: UserLibrary

    var body: some View {
        StartWatchingMenuButton(show: show.ref, library: library)
        if library.watchlist.contains(showID: show.id) {
            Button("Remove from Watchlist", systemImage: SearchViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                Task { await library.removeFromWatchlist(show.ref) }
            }
        } else {
            Button("Add to Watchlist", systemImage: SearchViewConstants.Symbol.addToWatchlist) {
                Task { await library.saveForLater(show.ref) }
            }
        }
        if let link = WebLink.show(show.id) {
            ShareLink(item: link, subject: Text(verbatim: show.name)) {
                Label("Share", systemImage: AppSymbols.share)
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    let environment = PreviewSamples.environment()
    VStack {
        if let show = model.trending.first {
            Menu(show.name) {
                SearchPosterMenu(show: show, library: environment.data.members.library(for: PreviewSamples.user.id))
            }
        }
    }
    .task { await model.loadTrending() }
}
