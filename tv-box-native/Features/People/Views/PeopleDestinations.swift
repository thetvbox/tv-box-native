import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxProfile
import TVBoxSocial

extension View {
    /// Pushes any people page from this stack; shows zoom out of the poster they were opened from when `zoom` is given.
    func peopleDestinations(user: AppUser, data: DataServices, zoom: Namespace.ID? = nil) -> some View {
        navigationDestination(for: PeopleRoute.self) { route in
            PeopleDestination(route: route, user: user, data: data, zoom: zoom)
                .environment(\.peopleZoom, zoom)
        }
        .environment(\.peopleZoom, zoom)
    }
}

/// The page for one people route.
private struct PeopleDestination: View {
    let route: PeopleRoute
    let user: AppUser
    let data: DataServices
    let zoom: Namespace.ID?

    var body: some View {
        switch route {
        case .show(let show):
            showDetail(show)
        case .members:
            MembersView(model: data.members.directory(for: user.id))
        case .member(let member):
            MemberProfileView(route: member, user: user, data: data)
        case .diary(let member, let show):
            ShowDiaryView(member: member, show: show, data: data)
        case .compare(let member):
            CompareView(member: member, user: user, data: data)
        case .list(let list):
            ListDetailView(route: list, user: user, data: data)
        case .friendsWatching:
            FriendsWatchingView(model: data.members.activity(for: user.id))
        case .watchlist:
            WatchlistGridView(library: data.members.library(for: user.id))
        case .continueWatching:
            ContinueWatchingPage(model: data.members.home(for: user.id), data: data)
        case .library(let member, let section, let order):
            ProfileLibraryPage(model: profile(of: member), owner: owner(member), section: section, order: order)
        case .ratings(let member, let rating):
            RatingsPage(model: profile(of: member), owner: owner(member), rating: rating)
        case .follows(let member, let list):
            FollowListPage(list: list, people: people(list, of: member), members: directory)
        }
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    private func owner(_ member: MemberRoute) -> ProfileOwner {
        ProfileOwner(member: member, isYou: member.id == user.id)
    }

    /// Your own profile, or the member's as their profile page already read it.
    private func profile(of member: MemberRoute) -> ProfileModel {
        member.id == user.id ? data.members.profile(for: user.id) : data.members.publicProfile(of: member.id)
    }

    /// Who's in one of a member's follow lists; yours comes from Members, which keeps it current as you follow people.
    private func people(_ list: FollowList, of member: MemberRoute) -> [Member] {
        if member.id == user.id {
            return list == .followers ? directory.followers : directory.following
        }
        let model = profile(of: member)
        return directory.people(list == .followers ? model.followerIDs : model.followingIDs)
    }

    @ViewBuilder private func showDetail(_ show: ShowRoute) -> some View {
        let page = ShowDetailView(route: show, user: user, library: data.members.library(for: user.id), services: data.showDetail)
        if let zoom, let source = show.zoomSource {
            page.navigationTransition(.zoom(sourceID: source, in: zoom))
        } else {
            page
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    NavigationStack {
        NavigationLink("Members", value: PeopleRoute.members)
            .peopleDestinations(user: PreviewSamples.user, data: environment.data)
    }
}
