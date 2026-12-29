import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The Friends tab: what the people you follow are watching now, then what each did, day by day.
struct ActivityView: View {
    let user: AppUser
    let model: ActivityModel
    let data: DataServices
    let routes: AppRoutes
    let bell: NotificationsBellButton
    @State private var stack: PeopleStack
    @Namespace private var zoom

    init(user: AppUser, model: ActivityModel, data: DataServices, routes: AppRoutes, bell: NotificationsBellButton) {
        self.user = user
        self.model = model
        self.data = data
        self.routes = routes
        self.bell = bell
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.activityPath))
    }

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.activityPath) {
            following
                .background(Palette.groupedBackground)
                .navigationTitle("Friends")
                .titleBesideButtons()
                .toolbar { toolbar }
                .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .task { await model.load() }
        // Someone followed since the feed was read brings what they did with them.
        .task(id: model.isMissingSomeone) { if model.isMissingSomeone { await model.refresh() } }
        .task { await library.loadStatuses() }
        .task { if library.watched.summariesPhase.needsLoad { await library.watched.loadSummaries() } }
        .task { await reactions.load() }
        .background { Color.clear.errorAlert(message: library.shelfError, dismiss: library.dismissShelfError) }
        .undoToast(model.undo)
    }

    private var reactions: ReactionsModel {
        data.members.reactions(for: user.id)
    }

    private var library: UserLibrary {
        data.members.library(for: user.id)
    }

    private var directory: MembersModel {
        data.members.directory(for: user.id)
    }

    private var following: some View {
        let failure = LoadFailureView(
            title: "Couldn't Load Your Friends", message: model.loadError, retryID: AccessibilityID.Activity.retry
        ) {
            await model.load()
        }
        return PhasedContent(phase: model.phase, failure: failure) { loaded } placeholder: { ActivityPlaceholder() }
            .errorAlert(message: reactions.errorMessage, dismiss: reactions.dismissError)
    }

    @ViewBuilder private var loaded: some View {
        if model.isEmpty {
            ActivityEmptyState(user: user, model: model, requests: directory.requests)
        } else {
            feed
        }
    }

    private var feed: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Metrics.spacingLarge) {
                notices
                if !model.watching.isEmpty { watching }
                if let latest = model.days.first { latestHeading(latest) }
                ForEach(model.days) { day in
                    VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                        if day.id != model.days.first?.id { heading(of: day) }
                        cards(of: day)
                    }
                    .pageMargins()
                }
            }
            .padding(.top, Metrics.spacingXSmall)
            .padding(.bottom, Metrics.spacingLarge)
            .motionSensitiveAnimation(.snappy, value: model.itemIDs)
        }
        .accessibilityIdentifier(AccessibilityID.Activity.screen)
        .pullToRefresh {
            async let reread: Void = reactions.load()
            await model.refresh()
            await reread
            model.markSeen()
        }
    }

    /// Who's asking to follow, what went wrong, and how much is new, when there's any of it.
    @ViewBuilder private var notices: some View {
        FollowRequestsLink(requests: directory.requests, isCard: true)
            .pageMargins()
        if let message = model.loadError {
            ErrorText(message: message, alignment: .center)
                .frame(maxWidth: .infinity)
                .pageMargins()
        }
        if model.newCount > 0 {
            Label("^[\(model.newCount) new update](inflect: true) since you last looked", systemImage: ActivityViewConstants.Symbol.new)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .pageMargins()
                .accessibilityIdentifier(AccessibilityID.Activity.newCount)
        }
    }

    /// A friend a card, what each watched last, like Home's shelves.
    private var watching: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeSectionHeader("Watching Now", seeAll: .friendsWatching, seeAllIdentifier: AccessibilityID.Activity.seeAllWatching)
            WatchingShelf(cards: Array(model.watching.prefix(ActivityViewConstants.shelfLimit))) { friend in
                FriendWatchingTile(entry: friend.latest, caption: .friend(others: friend.others.count), model: model)
            }
            .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Activity.watching)
        }
    }

    /// The feed's name beside the one control that changes it, once there's a choice of kinds, over its newest day.
    private func latestHeading(_ day: ActivityDay) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(Text("Latest")) {
                if model.kinds.count > ActivityViewConstants.fewestKinds { ActivityKindPicker(model: model) }
            }
            heading(of: day)
        }
        .pageMargins()
        // Belongs to the cards right under it.
        .padding(.bottom, -Metrics.spacingSmall)
    }

    private func heading(of day: ActivityDay) -> some View {
        (day.day.map { DayHeading(day: $0).text } ?? Text("A While Ago"))
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.secondaryText)
            .accessibilityAddTraits(.isHeader)
    }

    /// A friend a card, side by side where there's room.
    private func cards(of day: ActivityDay) -> some View {
        TileGrid(minimumWidth: ActivityViewConstants.cardMinimumWidth, spacing: Metrics.spacingSmall) {
            ForEach(day.friends) { friend in
                FriendDayCard(friend: friend, model: model, library: library, reactions: reactions)
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            NavigationLink(value: PeopleRoute.findPeople) {
                Label("Add Friends", systemImage: PeopleViewConstants.Symbol.find)
            }
            .accessibilityIdentifier(AccessibilityID.Activity.findPeople)
        }
        AdaptiveToolbarSpacer()
        ToolbarItem(placement: .topBarTrailing) { bell }
    }
}

/// Why the feed is empty and what to do: add friends, or invite them.
private struct ActivityEmptyState: View {
    let user: AppUser
    let model: ActivityModel
    let requests: [Member]

    var body: some View {
        ContentUnavailableView {
            Label(model.followsNobody ? "See What Friends Watch" : "Nothing New Yet", systemImage: ActivityViewConstants.Symbol.empty)
        } description: {
            Group {
                if model.followsNobody {
                    Text("Follow people you know, and what they watch, finish, and rate shows up here.")
                } else {
                    Text("The people you follow haven't finished or rated anything yet.")
                }
            }
            .foregroundStyle(Palette.secondaryText)
        } actions: {
            NavigationLink(value: PeopleRoute.findPeople) {
                Label("Add Friends", systemImage: PeopleViewConstants.Symbol.find)
            }
            .prominentActionStyle()
            .accessibilityIdentifier(AccessibilityID.Activity.findFirstPeople)
            InviteButton(user: user) { Text("Invite Friends") }
                .secondaryActionStyle()
        }
        .safeAreaInset(edge: .top) {
            FollowRequestsLink(requests: requests, isCard: true)
                .pageMargins()
                .padding(.top, Metrics.spacingXSmall)
        }
    }
}

/// Grey cards in the feed's shape while it loads, so the screen doesn't jump when it arrives.
private struct ActivityPlaceholder: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                Text(verbatim: "Watching Now")
                    .textRole(.sectionTitle)
                ForEach(0..<ActivityViewConstants.placeholderCards, id: \.self) { _ in
                    HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                        PosterImage(path: nil, compact: true)
                            .frame(width: ActivityViewConstants.cardPosterWidth)
                        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                            Text(verbatim: "Someone finished a show")
                            Text(verbatim: "Today")
                                .font(.footnote)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(Metrics.spacingMedium)
                    .cardBackground()
                }
            }
            .pageMargins()
        }
        .redacted(reason: .placeholder)
        .disabled(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading what your friends watched"))
    }
}

#Preview {
    let environment = PreviewSamples.environment()
    let user = PreviewSamples.user
    ActivityView(
        user: user,
        model: environment.data.members.activity(for: user.id),
        data: environment.data,
        routes: environment.routes,
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
