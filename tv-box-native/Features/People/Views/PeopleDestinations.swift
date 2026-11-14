import SwiftUI
import TVBoxCore
import TVBoxData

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
        }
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
    let environment = AppEnvironment(mode: .uiTest(.watching))
    NavigationStack {
        NavigationLink("Members", value: PeopleRoute.members)
            .peopleDestinations(user: AppUser.sample(), data: environment.data)
    }
}
