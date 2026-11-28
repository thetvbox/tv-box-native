import TVBoxData
import TVBoxHome

extension ShowRoute {
    /// A show in progress, opening on its next episode.
    init(_ card: UpNextCard) {
        self.init(id: card.id, name: card.name, posterPath: card.posterPath)
        focusesNextUp = true
    }

    init(_ upcoming: UpcomingEpisode) {
        self.init(id: upcoming.showID, name: upcoming.showName, posterPath: upcoming.posterPath)
    }

    init(_ item: WatchlistItem) {
        self.init(id: item.showID, name: item.showName, posterPath: item.showPosterPath)
    }
}
