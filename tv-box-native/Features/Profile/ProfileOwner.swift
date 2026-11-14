import Foundation

/// Whose profile is showing: yours, which you can change, or another member's, whose shows open their diary of that show.
struct ProfileOwner {
    let member: MemberRoute
    let isYou: Bool

    /// The page a show row opens: Show Detail on your profile, the member's history with the show on theirs.
    func route(for show: ShowRoute) -> PeopleRoute {
        isYou ? .show(show) : .diary(member, show)
    }
}
