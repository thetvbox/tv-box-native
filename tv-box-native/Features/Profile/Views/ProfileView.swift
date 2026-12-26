import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxRecap
import TVBoxSocial
import UIKit

/// The Profile tab: you and your follows, your year in review in its season, your stats and ratings, then your library.
struct ProfileView: View {
    let user: AppUser
    let model: ProfileModel
    let members: MembersModel
    let data: DataServices
    let routes: AppRoutes
    @State private var recap: RecapModel?
    /// What the review zooms open from: the season's card or Watch Time's row.
    @State private var recapSource = RecapViewConstants.transitionID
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
        .task {
            await model.load()
            await model.refreshIfStale()
        }
        .fullScreenCover(item: $recap) { recap in
            RecapView(model: recap)
                .navigationTransition(.zoom(sourceID: recapSource, in: zoom))
        }
        .onDayChange(model.dayChanged)
        .errorAlert(message: model.saveError, dismiss: model.dismissSaveError)
        .background { Color.clear.followSaveErrorAlert(members) }
        .undoToast(model.undo)
    }

    private var content: some View {
        PhasedContent(phase: model.phase, failure: failure) { loaded }
    }

    private var loaded: some View {
        ProfileBody(
            model: model,
            owner: ProfileOwner(member: MemberRoute(id: user.id, username: user.username), isYou: true),
            review: YearInReviewLink(featured: model.featuredYear, zoom: zoom) { year in
                openReview(of: year, from: RecapViewConstants.rowTransitionID)
            },
            header: { header }
        )
    }

    @ViewBuilder private var header: some View {
        ProfileHeader(
            name: PersonName(user),
            username: user.username,
            followerCount: model.followerCount,
            followingCount: model.followingCount,
            member: MemberRoute(id: user.id, username: user.username),
            owner: user
        )
        if let year = model.featuredYear {
            RecapEntryCard(year: year, zoom: zoom) { openReview(of: year, from: RecapViewConstants.transitionID) }
        }
    }

    private func openReview(of year: Int, from source: String) {
        recapSource = source
        recap = model.yearInReview(opening: year)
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
                    Label("Share Profile", systemImage: AppSymbols.share)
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

private extension View {
    /// Runs at midnight, and on return when the day changed while the app was away, which is when iOS sends this.
    func onDayChange(_ action: @escaping () -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in action() }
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
