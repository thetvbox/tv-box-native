import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxRecap
import TVBoxSocial

/// The Profile tab: you and your follows, your year in review, your stats and ratings, then your diary, shows, watchlist, and lists.
struct ProfileView: View {
    let user: AppUser
    let model: ProfileModel
    let members: MembersModel
    let data: DataServices
    let routes: AppRoutes
    @State private var followList: FollowList?
    @State private var recap: RecapModel?
    @State private var stack: PeopleStack
    @Namespace private var zoom

    init(user: AppUser, model: ProfileModel, members: MembersModel, data: DataServices, routes: AppRoutes) {
        self.user = user
        self.model = model
        self.members = members
        self.data = data
        self.routes = routes
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.profilePath))
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.profilePath) {
            content
                .navigationTitle("Profile")
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier(AccessibilityID.Profile.screen)
                .toolbar { toolbar }
                .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .task { await model.load() }
        .sheet(item: $followList) { list in
            FollowListSheet(
                list: list,
                people: list == .followers ? members.followers : members.following,
                members: members,
                user: user,
                data: data
            )
        }
        .fullScreenCover(item: $recap) { recap in
            RecapView(model: recap)
                .navigationTransition(.zoom(sourceID: RecapViewConstants.transitionID, in: zoom))
        }
        .errorAlert(message: model.saveError, dismiss: model.dismissSaveError)
        .background { Color.clear.followSaveErrorAlert(members) }
        .undoToast(model.undo)
    }

    private var content: some View {
        PhasedContent(phase: model.phase, failure: failure) { loaded }
    }

    private var loaded: some View {
        ProfileBody(model: model, owner: ProfileOwner(member: MemberRoute(id: user.id, username: user.username), isYou: true)) {
            ProfileHeader(
                name: PersonName(user),
                username: user.username,
                followerCount: model.followerCount,
                followingCount: model.followingCount,
                onFollowers: { followList = .followers },
                onFollowing: { followList = .following }
            )
            if let year = model.latestActiveYear {
                RecapEntryCard(year: year, zoom: zoom) { recap = model.yearInReview() }
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink(value: PeopleRoute.members) {
                Label("Members", systemImage: PeopleViewConstants.Symbol.members)
            }
            .accessibilityIdentifier(AccessibilityID.Profile.members)
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if let link = WebLink.profile(user.username) {
                ShareLink(item: link, subject: Text(PersonName(user).full)) {
                    Label("Share Profile", systemImage: ProfileViewConstants.Symbol.share)
                }
                .accessibilityIdentifier(AccessibilityID.Profile.share)
            }
            Button("Settings", systemImage: ShellViewConstants.Symbol.settings) {
                routes.showingSettings = true
            }
            .accessibilityIdentifier(AccessibilityID.Profile.settings)
        }
    }

    private var failure: some View {
        LoadFailureView(title: "Couldn't Load Your Profile", message: model.loadError, retryID: AccessibilityID.Profile.retry) {
            await model.load()
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    let user = PreviewSamples.user
    ProfileView(
        user: user,
        model: environment.data.members.profile(for: user.id),
        members: environment.data.members.directory(for: user.id),
        data: environment.data,
        routes: environment.routes
    )
}
