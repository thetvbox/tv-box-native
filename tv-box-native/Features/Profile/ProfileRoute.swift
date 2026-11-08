import Foundation

/// A page Profile can push: a show, or the Members directory.
enum ProfileRoute: Hashable {
    case show(ShowRoute)
    case members
}

/// Which follow list a sheet shows.
enum FollowList: Identifiable {
    case followers
    case following

    var id: Self { self }
}
