import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// The Activity tab: what friends are watching now as a shelf, then who finished, rated, and followed what, day by day.
struct ActivityView: View {
    let user: AppUser
    let model: ActivityModel
    let data: DataServices
    let routes: AppRoutes
    let bell: NotificationsBellButton
    @State private var stack: PeopleStack
    @Namespace private var zoom
    @Environment(\.dynamicTypeSize) private var typeSize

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
            content
                .navigationTitle("Activity")
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier(AccessibilityID.Activity.screen)
                .toolbar { toolbar }
                .peopleDestinations(user: user, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
        .task { await model.load() }
        .alert("Couldn't Save", isPresented: saveErrorShown, presenting: model.saveError) { _ in
            Button("OK", role: .cancel) {}
        } message: { message in
            Text(message)
        }
        .undoToast(model.undo)
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loaded:
            loaded
        case .failed:
            ContentUnavailableView {
                Label("Couldn't Load Activity", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.Activity.retry)
            }
        default:
            ActivityPlaceholder()
        }
    }

    @ViewBuilder private var loaded: some View {
        if model.isEmptyInScope {
            ActivityEmptyState(model: model)
        } else if model.days.isEmpty, model.watching.isEmpty {
            ContentUnavailableView {
                Label("No Matching Activity", systemImage: ActivityViewConstants.Symbol.filter)
            } description: {
                Text("Nothing in this view matches those filters.")
            } actions: {
                Button("Clear Filters") { model.clearFilters() }
            }
        } else {
            feed
        }
    }

    private var feed: some View {
        List {
            if let message = model.loadError {
                Section {
                    ErrorText(message: message, alignment: .center)
                }
                .listRowBackground(Color.clear)
            }
            if !model.watching.isEmpty {
                Section {
                    WatchingShelf(model: model)
                } header: {
                    Button {
                        stack.open(.friendsWatching)
                    } label: {
                        HStack(spacing: Metrics.spacingTiny) {
                            SectionTitle("Watching Now")
                            Image(systemName: ActivityViewConstants.Symbol.chevron)
                                .font(.headline)
                                .foregroundStyle(Palette.secondaryText)
                        }
                        .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(AccessibilityID.Activity.seeAllWatching)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            ForEach(model.days) { day in
                Section {
                    ForEach(day.items) { item in
                        ActivityRow(item: item, model: model)
                    }
                } header: {
                    SectionTitle(day.day.map { DayHeading(day: $0).text } ?? Text("A While Ago"))
                }
            }
        }
        .refreshable {
            await model.refresh()
            model.markSeen()
        }
        .motionSensitiveAnimation(.snappy, value: model.days.flatMap(\.items).map(\.id))
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            ActivityFilterMenu(model: model)
        }
        ToolbarItem(placement: .principal) {
            scopePicker
        }
        ToolbarItem(placement: .topBarTrailing) { bell }
    }

    /// Following and Everyone as segments, like Phone's All and Missed, turning into a menu at the largest text sizes.
    @ViewBuilder private var scopePicker: some View {
        let picker = Picker("Show", selection: Binding(get: { model.scope }, set: { model.choose($0) })) {
            Text("Following").tag(ActivityScope.following)
            Text("Everyone").tag(ActivityScope.everyone)
        }
        .accessibilityIdentifier(AccessibilityID.Activity.scope)
        .sensoryFeedback(.selection, trigger: model.scope)
        if typeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented).fixedSize()
        }
    }

    private var saveErrorShown: Binding<Bool> {
        Binding(get: { model.saveError != nil }, set: { shown in if !shown { model.dismissSaveError() } })
    }
}

/// What friends are watching now as a row of posters, each with the friend's monogram on its corner.
private struct WatchingShelf: View {
    let model: ActivityModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Metrics.spacingSmall) {
                ForEach(model.watching.prefix(ActivityViewConstants.shelfLimit)) { entry in
                    FriendWatchingTile(entry: entry, model: model)
                        .frame(width: typeSize.isAccessibilitySize ? ActivityViewConstants.largeTileWidth : ActivityViewConstants.tileWidth)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, Metrics.spacingXSmall)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        .motionSensitiveAnimation(.snappy, value: model.watching.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Activity.watching)
    }
}

/// Why the feed is empty and what to do: find people to follow, or look at everyone instead.
private struct ActivityEmptyState: View {
    let model: ActivityModel

    var body: some View {
        if model.scope == .following, model.followsNobody {
            ContentUnavailableView {
                Label("Follow People You Know", systemImage: ActivityViewConstants.Symbol.empty)
            } description: {
                Text("When you follow people, what they watch, finish, and rate shows up here.")
            } actions: {
                NavigationLink(value: PeopleRoute.members) {
                    Label("Find People", systemImage: ActivityViewConstants.Symbol.findPeople)
                }
                .buttonStyle(.glassProminent)
                .accessibilityIdentifier(AccessibilityID.Activity.findPeople)
                everyoneButton
            }
        } else if model.scope == .following {
            ContentUnavailableView {
                Label("Nothing New Yet", systemImage: ActivityViewConstants.Symbol.empty)
            } description: {
                Text("The people you follow haven't finished or rated anything yet.")
            } actions: {
                everyoneButton
            }
        } else {
            ContentUnavailableView(
                "No Activity Yet",
                systemImage: ActivityViewConstants.Symbol.empty,
                description: Text("When anyone in the group finishes or rates a show, it shows up here.")
            )
        }
    }

    private var everyoneButton: some View {
        Button("See Everyone", systemImage: ActivityViewConstants.Symbol.everyone) { model.choose(.everyone) }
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
    let environment = AppEnvironment(mode: .uiTest(.watching))
    let user = AppUser.sample()
    ActivityView(
        user: user,
        model: environment.data.members.activity(for: user.id),
        data: environment.data,
        routes: environment.routes,
        bell: NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    )
}
