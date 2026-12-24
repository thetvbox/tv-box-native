import Foundation
import TVBoxData

extension ShowDetailModel {
    /// The show's page on IMDb.
    public var imdbURL: URL? {
        guard let id = show?.externalIDs?.imdbID, !id.isEmpty else { return nil }
        return ShowDetailConstants.imdbTitleURL?.appending(path: id)
    }

    /// The show's page on Rotten Tomatoes, or its search when only a score is known; nil when neither is.
    public var rottenTomatoesURL: URL? {
        if let rottenTomatoesPage { return rottenTomatoesPage }
        guard externalRatings?.rottenTomatoesScore != nil, let name = show?.name else { return nil }
        return ShowDetailConstants.rottenTomatoesSearchURL?
            .appending(queryItems: [URLQueryItem(name: ShowDetailConstants.rottenTomatoesQuery, value: name)])
    }
}
