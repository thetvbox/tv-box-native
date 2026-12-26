import Foundation
import TVBoxData

public nonisolated extension ActivityFeedItem {
    /// The member who did it: who rated or finished the show, or who followed someone.
    var actorID: UUID {
        switch self {
        case .show(let event): event.userID
        case .follow(let event): event.followerID
        }
    }

    /// Finished on a day nobody remembers.
    var isUndated: Bool {
        if case .show(let event) = self { return event.atUnknown }
        return false
    }
}
