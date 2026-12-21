import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxSearch

/// What a long press on a search result offers, like the TV app's: save the show for later or take it off, and share it.
struct SearchPosterMenu: View {
    let show: TmdbShowSummary
    let library: UserLibrary
    let userID: UUID
    /// Never suggests the show again; only Picks for You offers it.
    var notInterested: (() -> Void)?

    var body: some View {
        if library.watchlist.contains(showID: show.id) {
            Button("Remove from Watchlist", systemImage: SearchViewConstants.Symbol.removeFromWatchlist, role: .destructive) {
                Task {
                    let message = String(localized: "Removed \(show.name) from Watchlist")
                    await library.watchlist.remove(showID: show.id, undoMessage: message)
                }
            }
        } else {
            Button("Add to Watchlist", systemImage: SearchViewConstants.Symbol.addToWatchlist) {
                Task {
                    let ref = ShowRef(id: show.id, name: show.name, posterPath: show.posterPath)
                    await library.watchlist.save(WatchlistItem.draft(userID: userID, show: ref, at: .now))
                }
            }
        }
        if let notInterested {
            Button("Not Interested", systemImage: SearchViewConstants.Symbol.notInterested, action: notInterested)
        }
        if let link = WebLink.show(show.id) {
            ShareLink(item: link, subject: Text(verbatim: show.name)) {
                Label("Share", systemImage: SearchViewConstants.Symbol.share)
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
                let user = PreviewSamples.user
                SearchPosterMenu(show: show, library: environment.data.members.library(for: user.id), userID: user.id)
            }
        }
    }
    .task { await model.loadTrending() }
}
