import TVBoxData

/// A show to open in Show Detail, carrying what the screen it came from already knows so the page fills in at once.
struct ShowRoute: Hashable {
    let id: Int
    let name: String
    let posterPath: String?
    /// The wide artwork, when the screen it came from knows it, for the page's hero from its first frame.
    var backdropPath: String?
    /// The service it streams on, when the screen it came from knows it.
    var provider: ResolvedProvider?
    /// Which of several posters of the same show the page zooms out of, when a screen shows the show more than once.
    var zoomSource: String?

    init(id: Int, name: String, posterPath: String?, zoomSource: String? = nil) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
        self.zoomSource = zoomSource
    }

    init(_ show: TmdbShowSummary) {
        self.init(id: show.id, name: show.name, posterPath: show.posterPath)
        backdropPath = show.backdropPath
    }

    init(_ item: ShowListItem, zoomSource: String? = nil) {
        self.init(id: item.showID, name: item.showName, posterPath: item.showPosterPath, zoomSource: zoomSource)
    }

    /// The same show, zooming out of one particular poster or card.
    func zooming(from source: String) -> ShowRoute {
        var route = self
        route.zoomSource = source
        return route
    }
}
