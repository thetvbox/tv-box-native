import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxSearch
import TVBoxShowDetail

/// What a long press on a search result offers, like the TV app's: save the show for later or take it off, and share it.
struct SearchPosterMenu: View {
    let show: TmdbShowSummary
    let library: UserLibrary
    let userID: UUID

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
        if let link = ShowDetailConstants.shareURL(showID: show.id) {
            ShareLink(item: link, subject: Text(verbatim: show.name)) {
                Label("Share", systemImage: SearchViewConstants.Symbol.share)
            }
        }
    }
}

#Preview {
    @Previewable @State var model = SearchModel(
        services: AppEnvironment(mode: .uiTest(.watching)).data.search,
        recents: RecentSearches(userID: AppUser.sample().id)
    )
    let environment = AppEnvironment(mode: .uiTest(.watching))
    VStack {
        if let show = model.trending.first {
            Menu(show.name) {
                let user = AppUser.sample()
                SearchPosterMenu(show: show, library: environment.data.members.library(for: user.id), userID: user.id)
            }
        }
    }
    .task { await model.loadTrending() }
}
