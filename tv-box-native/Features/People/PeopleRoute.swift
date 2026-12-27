import Foundation
import TVBoxData
import TVBoxProfile

/// A page the tabs can push: a show, a member and what they did, a list, finding and answering people, or part of a profile.
enum PeopleRoute: Hashable {
    case show(ShowRoute)
    case findPeople
    case followRequests
    case member(MemberRoute)
    /// Someone known only by username, as a shared link or a push names them.
    case username(String)
    case diary(MemberRoute, ShowRoute)
    case compare(MemberRoute)
    case list(ListRoute)
    case friendsWatching
    case watchlist
    /// A part of a member's library on its own page, finished shows opening in the given order.
    case library(MemberRoute, ProfileSection, HistoryOrder)
    /// A member's ratings, every one or only those of one value.
    case ratings(MemberRoute, Double?)
    /// A member's followers or the people they follow.
    case follows(MemberRoute, FollowList)
}

/// A member to open, by id, with the username to show while their profile loads or if they are gone.
struct MemberRoute: Hashable {
    let id: UUID
    let username: String

    init(id: UUID, username: String) {
        self.id = id
        self.username = username
    }

    init(_ member: Member) {
        self.init(id: member.id, username: member.username)
    }
}

/// One member's list, with its name to show while it loads.
struct ListRoute: Hashable {
    let id: UUID
    let owner: MemberRoute
    let name: String
}

/// Which of a member's follow lists a page shows.
enum FollowList: Hashable {
    case followers
    case following
}
