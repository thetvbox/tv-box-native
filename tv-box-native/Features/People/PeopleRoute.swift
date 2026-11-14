import Foundation
import TVBoxData

/// A page the tabs can push: a show, a member and what they did, a list, Members, what friends are watching, or your watchlist.
enum PeopleRoute: Hashable {
    case show(ShowRoute)
    case members
    case member(MemberRoute)
    case diary(MemberRoute, ShowRoute)
    case compare(MemberRoute)
    case list(ListRoute)
    case friendsWatching
    case watchlist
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

/// Which follow list a sheet shows.
enum FollowList: Identifiable {
    case followers
    case following

    var id: Self { self }
}
