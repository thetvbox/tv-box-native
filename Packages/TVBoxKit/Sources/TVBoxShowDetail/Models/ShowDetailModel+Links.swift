import Foundation
import TVBoxData

extension ShowDetailModel {
    /// The show's page on IMDb, or IMDb's search for its name when TMDB doesn't know the page.
    public var imdbURL: URL? {
        guard let show else { return nil }
        if let id = show.externalIDs?.imdbID, !id.isEmpty { return ShowDetailConstants.imdbTitleURL?.appending(path: id) }
        return ShowDetailConstants.imdbSearchURL?
            .appending(queryItems: [URLQueryItem(name: ShowDetailConstants.imdbQuery, value: show.name)])
    }

    /// The show's page on Rotten Tomatoes, or its search for the show's name until the page is known.
    public var rottenTomatoesURL: URL? {
        if let page = externalRatings?.rottenTomatoesPage { return page }
        guard let show else { return nil }
        return ShowDetailConstants.rottenTomatoesSearchURL?
            .appending(queryItems: [URLQueryItem(name: ShowDetailConstants.rottenTomatoesQuery, value: show.name)])
    }
}
