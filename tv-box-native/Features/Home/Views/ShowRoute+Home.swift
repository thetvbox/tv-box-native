import TVBoxData
import TVBoxHome

extension ShowRoute {
    /// A show in progress, with everything its tile already shows.
    init(_ card: UpNextCard) {
        self.init(id: card.id, name: card.name, posterPath: card.posterPath)
        backdropPath = card.show?.backdropPath
        provider = card.provider
    }
}
