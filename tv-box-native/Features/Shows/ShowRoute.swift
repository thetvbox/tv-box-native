import TVBoxData

/// A show to open in Show Detail, carrying what the screen it came from already knows so the page fills in at once.
struct ShowRoute: Hashable {
    let id: Int
    let name: String
    let posterPath: String?
    /// Which of several posters of the same show the page zooms out of, when a screen shows the show more than once.
    var zoomSource: String?
    /// True when the page should open on the episode to watch next, as it does from Continue Watching.
    var focusesNextUp = false

    init(id: Int, name: String, posterPath: String?, zoomSource: String? = nil) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
        self.zoomSource = zoomSource
    }

    init(_ show: TmdbShowSummary) {
        self.init(id: show.id, name: show.name, posterPath: show.posterPath)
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
