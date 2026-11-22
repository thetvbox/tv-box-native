import Foundation
import TVBoxData

extension ShowDetailModel {
    /// The show's page on IMDb, which opens the IMDb app when it's installed.
    public var imdbURL: URL? {
        guard let id = show?.externalIDs?.imdbID, !id.isEmpty else { return nil }
        return ShowDetailConstants.imdbTitleURL?.appending(path: id)
    }

    /// Rotten Tomatoes' search for the show, since OMDb gives its score but not its page.
    public var rottenTomatoesURL: URL? {
        guard let name = show?.name, let base = ShowDetailConstants.rottenTomatoesSearchURL else { return nil }
        return base.appending(queryItems: [URLQueryItem(name: ShowDetailConstants.rottenTomatoesQuery, value: name)])
    }
}
