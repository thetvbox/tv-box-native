import Foundation
import TVBoxData

/// Where Activity reads the whole group's rows from.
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
    let reactions: any ReactionsBackend

    public init(
        library: LibraryBackends,
        members: any MembersBackend,
        changes: any GroupChangesBackend,
        reactions: any ReactionsBackend
    ) {
        ratings = library.ratings
        watched = library.watched
        seasonRatings = library.seasonRatings
        started = library.started
        dismissed = library.dismissed
        dropped = library.dropped
        follows = library.follows
        self.members = members
        self.changes = changes
        self.reactions = reactions
    }
}
