import TVBoxData

/// A show to open in Show Detail, carrying what the screen it came from already knows so the page fills in at once.
struct ShowRoute: Hashable {
    let id: Int
    let name: String
    let posterPath: String?

    init(id: Int, name: String, posterPath: String?) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
    }

    init(_ show: TmdbShowSummary) {
        self.init(id: show.id, name: show.name, posterPath: show.posterPath)
    }
}
