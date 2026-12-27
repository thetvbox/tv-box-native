import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The Activity tab: what the people you follow are watching and did, day by day.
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
                .readableContentWidth()
                .accessibilityIdentifier(AccessibilityID.Activity.screen)
                .navigationTitle("Activity")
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
        let failure = LoadFailureView(title: "Couldn't Load Activity", message: model.loadError, retryID: AccessibilityID.Activity.retry) {
            await model.load()
        }
        return PhasedContent(phase: model.phase, failure: failure) { loaded } placeholder: { ActivityPlaceholder() }
            .errorAlert(message: reactions.errorMessage, dismiss: reactions.dismissError)
    }

    /// The filters only offer people with something here and kinds of activity they have, so they never hide everything.
    @ViewBuilder private var loaded: some View {
        if model.isEmpty {
            ActivityEmptyState(user: user, model: model, requests: directory.requests)
        } else {
            feed
        }
    }

    private var feed: some View {
        List {
            FollowRequestsLink(requests: directory.requests)
            filters
            if let message = model.loadError {
                Section {
                    ErrorText(message: message, alignment: .center)
                }
                .listRowBackground(Color.clear)
            }
            if model.newCount > 0 {
                Label("^[\(model.newCount) new update](inflect: true) since you last looked", systemImage: ActivityViewConstants.Symbol.new)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.accent)
                    .pageMargins()
                    .usesGroupedRowMargins()
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                    .accessibilityIdentifier(AccessibilityID.Activity.newCount)
            }
            if !model.watching.isEmpty {
                Section {
                    // Only the shelf runs edge to edge; the header keeps the inset the day headings have.
                    WatchingShelf(model: model)
                        .usesGroupedRowMargins()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: {
                    Button {
                        stack.open(.friendsWatching)
                    } label: {
                        HStack(spacing: Metrics.spacingTiny) {
                            SectionTitle("Watching Now")
                            Image(systemName: AppSymbols.disclosure)
                                .font(.headline)
                                .foregroundStyle(Palette.secondaryText)
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityHint(Text("Shows everything friends are watching."))
                    .accessibilityIdentifier(AccessibilityID.Activity.seeAllWatching)
                }
            }
            ForEach(model.days) { day in
                Section {
                    ForEach(day.items) { item in
                        ActivityRow(item: item, model: model, library: library, reactions: reactions)
                    }
                } header: {
                    SectionTitle(day.day.map { DayHeading(day: $0).text } ?? Text("A While Ago"))
                }
            }
        }
        .pullToRefresh {
            async let reread: Void = reactions.load()
            await model.refresh()
            await reread
            model.markSeen()
        }
        .motionSensitiveAnimation(.snappy, value: model.itemIDs)
        .motionSensitiveAnimation(.snappy, value: model.kind)
    }

    /// Whose activity shows, by face once there's more than one to choose from, then the kind picked in the bar's menu.
    private var filters: some View {
        Group {
            if model.people.count >= ActivityViewConstants.fewestFaces { PeopleFilterShelf(model: model) }
            if model.kind != .everything {
                AppliedFilterChip(title: model.kind.title) { model.choose(kind: .everything) }
                    .pageMargins()
            }
        }
        .usesGroupedRowMargins()
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            // Always in its place, and off while there's nothing to choose between.
            ActivityKindMenu(model: model)
                .disabled(model.isEmpty)
        }
        AdaptiveToolbarSpacer()
        ToolbarItem(placement: .topBarTrailing) { bell }
    }
}

/// What friends are watching now as a row of posters, each with the friend's monogram on its corner.
private struct WatchingShelf: View {
    let model: ActivityModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Shelf {
            ForEach(model.watching.prefix(ActivityViewConstants.shelfLimit)) { entry in
                FriendWatchingTile(entry: entry, model: model)
                    .frame(width: typeSize.isAccessibilitySize ? ActivityViewConstants.largeTileWidth : ActivityViewConstants.tileWidth)
            }
        }
        .contentMargins(.vertical, Metrics.spacingXSmall, for: .scrollContent)
        .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Activity.watching)
    }
}

/// Why the feed is empty and what to do: find people to follow, or invite them.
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
                Label("Find People", systemImage: PeopleViewConstants.Symbol.find)
            }
            .prominentActionStyle()
            .accessibilityIdentifier(AccessibilityID.Activity.findPeople)
            InviteLink(user: user) { Text("Invite Friends") }
                .secondaryActionStyle()
        }
        .safeAreaInset(edge: .top) {
            FollowRequestsLink(requests: requests, isCard: true)
                .pageMargins()
                .padding(.top, Metrics.spacingXSmall)
        }
    }
}

/// Grey rows in the feed's shape while it loads, so the screen doesn't jump when it arrives.
private struct ActivityPlaceholder: View {
    var body: some View {
        List {
            Section {
                ForEach(0..<ActivityViewConstants.placeholderRows, id: \.self) { _ in
                    HStack(spacing: Metrics.spacingSmall) {
                        Circle()
                            .frame(width: ActivityViewConstants.rowMonogramSize, height: ActivityViewConstants.rowMonogramSize)
                        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                            Text(verbatim: "Someone finished a show")
                            Text(verbatim: "Today")
                                .font(.footnote)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        PosterImage(path: nil, compact: true)
                            .frame(width: ActivityViewConstants.rowPosterWidth)
                    }
                }
            }
        }
        .redacted(reason: .placeholder)
        .disabled(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Loading activity"))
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
