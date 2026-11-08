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
    @State private var section: ProfileSection = .diary
    @State private var order: HistoryOrder = .recent
    @State private var filter = HistoryFilter()
    @State private var filtering = false
    @State private var followList: FollowList?
    @State private var naming = false
    @State private var listName = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        @Bindable var routes = routes
        NavigationStack(path: $routes.profilePath) {
            content
                .navigationTitle("Profile")
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier(AccessibilityID.Profile.screen)
                .toolbar { toolbar }
                .navigationDestination(for: ProfileRoute.self) { route in
                    switch route {
                    case .show(let show):
                        ShowDetailView(route: show, user: user, library: data.members.library(for: user.id), services: data.showDetail)
                    case .members:
                        MembersView(model: members, undo: model.undo)
                    }
                }
        }
        .task { await model.load() }
        .sheet(isPresented: $filtering) {
            HistoryFilterSheet(model: model, filter: $filter)
        }
        .sheet(item: $followList) { list in
            FollowListSheet(list: list, model: members, undo: model.undo)
        }
        .alert("New List", isPresented: $naming) {
            TextField("Name", text: $listName)
            Button("Cancel", role: .cancel) { listName = "" }
            Button("Create") { createList() }
                .disabled(listName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("Give the list a name, such as Comfort Shows.")
        }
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
            failure
        default:
            ProgressView()
                .controlSize(.large)
        }
    }

    private var loaded: some View {
        List {
            Section {
                ProfileHeader(
                    user: user,
                    followerCount: model.followerCount,
                    followingCount: model.followingCount,
                    onFollowers: { followList = .followers },
                    onFollowing: { followList = .following }
                )
                if let message = model.loadError {
                    ErrorText(message: message, alignment: .center)
                }
            }
            .listRowBackground(Color.clear)
            Section {
                ProfileStatsView(stats: model.stats) { open($0) }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            if !model.ratings.isEmpty {
                Section {
                    RatingChart(distribution: model.ratings) { routes.profilePath.append(.show($0)) }
                }
            }
            Section {
                sectionPicker
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            sectionContent
        }
        .refreshable { await model.refresh() }
        .motionSensitiveAnimation(.snappy, value: section)
    }

    @ViewBuilder private var sectionContent: some View {
        switch section {
        case .diary:
            DiarySection(model: model)
        case .history:
            HistorySection(model: model, order: $order, filter: $filter) { filtering = true }
        case .watchlist:
            WatchlistSection(model: model)
        case .dropped:
            DroppedSection(model: model)
        case .lists:
            ListsSection(model: model) { naming = true }
        }
    }

    /// Segments like the App Store's, turning into a menu once the largest text sizes would squeeze five labels.
    @ViewBuilder private var sectionPicker: some View {
        let picker = Picker("Section", selection: $section) {
            Text("Diary").tag(ProfileSection.diary)
            Text("History").tag(ProfileSection.history)
            Text("Watchlist").tag(ProfileSection.watchlist)
            Text("Dropped").tag(ProfileSection.dropped)
            Text("Lists").tag(ProfileSection.lists)
        }
        .accessibilityIdentifier(AccessibilityID.Profile.sections)
        if typeSize.isAccessibilitySize {
            picker.pickerStyle(.menu)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink(value: ProfileRoute.members) {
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

    /// Opens a section from its stat; Finished clears the filters and orders by finish date, so the list starts with what was counted.
    private func open(_ target: ProfileSection) {
        if target == .history {
            filter = HistoryFilter()
            order = .finished
        }
        section = target
    }

    private func createList() {
        let name = listName
        listName = ""
        Task {
            if await model.createList(named: name) { section = .lists }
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
