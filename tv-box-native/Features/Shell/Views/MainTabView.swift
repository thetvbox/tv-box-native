import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome
import TVBoxIntents
import TVBoxNotifications
import TVBoxShell

/// The signed-in app: Home, Activity, Search, and Profile in a Liquid Glass tab bar, with the sheets any screen or push can open.
struct MainTabView: View {
    let user: AppUser
    let environment: AppEnvironment
    @State private var whatsNew: WhatsNewStore
    @Environment(\.scenePhase) private var scenePhase

    init(user: AppUser, environment: AppEnvironment) {
        self.user = user
        self.environment = environment
        _whatsNew = State(initialValue: WhatsNewStore(notesVersion: WhatsNewNotes.version, defaults: environment.data.preferences))
    }

    var body: some View {
        @Bindable var routes = environment.routes
        let home = environment.data.members.home(for: user.id)
        let activity = environment.data.members.activity(for: user.id)
        TabView(selection: $routes.selectedTab) {
            Tab("Home", systemImage: ShellViewConstants.Symbol.home, value: AppTab.home) {
                HomeView(user: user, model: home, data: environment.data, routes: environment.routes, bell: bell)
            }
            Tab("Activity", systemImage: ShellViewConstants.Symbol.activity, value: AppTab.activity) {
                ActivityView(user: user, model: activity, data: environment.data, routes: environment.routes, bell: bell)
            }
            .badge(activity.newCount)
            Tab("Profile", systemImage: ShellViewConstants.Symbol.profile, value: AppTab.profile) {
                ProfileView(
                    user: user,
                    model: environment.data.members.profile(for: user.id),
                    data: environment.data,
                    routes: environment.routes
                )
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView(user: user, data: environment.data, routes: environment.routes)
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .minimizesTabBarOnScroll()
        .environment(\.appRoutes, environment.routes)
        .followSaveErrorAlert(environment.data.members.directory(for: user.id), isCovered: routes.showingNotifications)
        .sheet(isPresented: $routes.showingNotifications) {
            NotificationsListView(notifications: environment.notifications, user: user, data: environment.data, routes: environment.routes)
        }
        .sheet(isPresented: $routes.showingSettings) {
            SettingsView(user: user, environment: environment)
        }
        .sheet(item: $routes.importing) { request in
            ImportHistoryView(
                model: environment.data.members.importer(for: user.id, artwork: environment.images), files: request.files
            )
        }
        .sheet(isPresented: $whatsNew.isShowing) {
            WhatsNewView { whatsNew.dismiss() }
                .interactiveDismissDisabled()
        }
        .shakeToReport(
            isOn: environment.viewing.reportsOnShake,
            user: user,
            backend: environment.problemReports
        )
        .task {
            whatsNew.appeared()
            if let show = environment.gate.request?.show { environment.routes.comeBack(to: show) }
        }
        .asksForRating(environment.rating, atRest: routes.isAtRest && !whatsNew.isShowing && scenePhase == .active)
        .asksForNotifications(environment.push, home: home, follows: environment.data.members.library(for: user.id).follows)
        .schedulesEpisodeAlerts(environment.episodeAlerts, push: environment.push, home: home, userID: user.id)
        .modifier(HomeFollowers(home: home, environment: environment))
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await environment.notifications.refreshCount(userID: user.id)
            await environment.push.refresh()
            await refreshActivity(activity)
        }
        .task { await activity.followChanges() }
        .onChange(of: routes.selectedTab) { _, tab in
            if tab == .activity { activity.beginVisit() }
        }
        .onChange(of: activity.newCount) { _, count in
            if count > 0, routes.selectedTab == .activity { activity.markSeen() }
        }
    }

    /// Reads the group feed when the app comes forward, so the tab's badge counts what arrived while it was away.
    private func refreshActivity(_ activity: ActivityModel) async {
        async let reactions: Void = environment.data.members.reactions(for: user.id).load()
        if activity.phase.needsLoad {
            await activity.load()
        } else {
            await activity.refresh()
        }
        await reactions
    }

    private var bell: NotificationsBellButton {
        NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    }
}

/// The widgets, Spotlight, Siri, and the rating prompt following Home, read apart from the tabs so they don't all redraw with it.
private struct HomeFollowers: ViewModifier {
    let home: HomeModel
    let environment: AppEnvironment

    func body(content: Content) -> some View {
        content
            .onChange(of: home.finishedShows) { old, new in
                guard let old, let new, !new.subtracting(old).isEmpty else { return }
                environment.rating.finishedShow()
            }
            .onChange(of: home.markedCount) { environment.rating.markedEpisode() }
            // Nil until Home can tell, so the widgets, Spotlight, and Siri catch up once it has, then on every change.
            .task(id: home.phase == .loaded ? Glance(waiting: home.episodesWaiting, tracked: home.trackedShows) : nil) {
                await environment.glance.sync(home)
            }
    }

    /// What the widgets, Spotlight, and Siri show of Home.
    private struct Glance: Equatable {
        // periphery:ignore - only compared
        let waiting: [WaitingEpisode]?
        // periphery:ignore - only compared
        let tracked: [ShowEntity]
    }
}

#Preview {
    MainTabView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
}
