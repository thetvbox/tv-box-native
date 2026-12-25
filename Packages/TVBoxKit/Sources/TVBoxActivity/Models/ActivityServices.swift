import Foundation
import TVBoxData

/// Where Activity reads the whole group's rows from, and the catalog that knows each show's genres.
public nonisolated struct ActivityServices: Sendable {
    let ratings: any ShowRowBackend<ShowRating>
    let watched: any WatchedBackend
    let seasonRatings: any SeasonRatingBackend
    let started: any ShowRowBackend<ShowStarted>
    let dismissed: any ShowRowBackend<ShowDismissed>
    let dropped: any ShowRowBackend<ShowDropped>
    let follows: any FollowsBackend
    let members: any MembersBackend
    let changes: any GroupChangesBackend
    let catalog: ShowCatalog
    let reactions: any ReactionsBackend

    public init(
        library: LibraryBackends,
        seasonRatings: any SeasonRatingBackend,
        members: any MembersBackend,
        changes: any GroupChangesBackend,
        catalog: ShowCatalog,
        reactions: any ReactionsBackend
    ) {
        ratings = library.ratings
        watched = library.watched
        self.seasonRatings = seasonRatings
        started = library.started
        dismissed = library.dismissed
        dropped = library.dropped
        follows = library.follows
        self.members = members
        self.changes = changes
        self.catalog = catalog
        self.reactions = reactions
    }
}
