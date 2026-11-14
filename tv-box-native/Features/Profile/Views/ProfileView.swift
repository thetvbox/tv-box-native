import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxSocial

/// The Profile tab: you and your follows, your stats and ratings, then your diary, finished shows, watchlist, dropped shows, and lists.
struct ProfileView: View {
    let user: AppUser
    let model: ProfileModel
    let members: MembersModel
    let data: DataServices
    let routes: AppRoutes
    @State private var followList: FollowList?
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
        .alert("Couldn't Save", isPresented: saveErrorShown, presenting: model.saveError) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
        .background { Color.clear.followSaveErrorAlert(members) }
        .undoToast(model.undo)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loaded:
            loaded
        case .failed:
            failure
        default:
            ProgressView()
                .controlSize(.large)
        }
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
            if let link = URL(string: ProfileViewConstants.profileLinkBase + user.username) {
                ShareLink(item: link, subject: Text(PersonName(user).full)) {
                    Label("Share Profile", systemImage: ProfileViewConstants.Symbol.share)
                }
            }
            Button("Settings", systemImage: ShellViewConstants.Symbol.settings) {
                routes.showingSettings = true
            }
            .accessibilityIdentifier(AccessibilityID.Profile.settings)
        }
    }

    private var failure: some View {
        ContentUnavailableView {
            Label("Couldn't Load Your Profile", systemImage: AppSymbols.warning)
        } description: {
            model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
        } actions: {
            Button("Try Again") {
                Task { await model.load() }
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier(AccessibilityID.Profile.retry)
        }
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { model.saveError != nil }, set: { shown in if !shown { model.dismissSaveError() } })
    }
}

#Preview {
    let environment = AppEnvironment(mode: .uiTest(.watching))
    let user = AppUser.sample()
    ProfileView(
        user: user,
        model: environment.data.members.profile(for: user.id),
        members: environment.data.members.directory(for: user.id),
        data: environment.data,
        routes: environment.routes
    )
}
