import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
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
                    members: environment.data.members.directory(for: user.id),
                    data: environment.data,
                    routes: environment.routes
                )
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView(user: user, data: environment.data, routes: environment.routes)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: home.upNext != nil) {
            if let card = home.upNext, let episode = card.readyEpisode {
                UpNextAccessory(card: card, episode: episode) {
                    environment.routes.openOnHome(ShowRoute(card))
                } onMark: {
                    await home.markNextWatched(showID: card.id)
                }
            }
        }
        .sheet(isPresented: $routes.showingNotifications) {
            NotificationsListView(notifications: environment.notifications, user: user, data: environment.data, routes: environment.routes)
                .privacyCovered(environment.appLock.isObscured)
        }
        .sheet(isPresented: $routes.showingSettings) {
            SettingsView(user: user, environment: environment)
                .privacyCovered(environment.appLock.isObscured)
        }
        .sheet(isPresented: $whatsNew.isShowing) {
            WhatsNewView { whatsNew.dismiss() }
                .interactiveDismissDisabled()
                .privacyCovered(environment.appLock.isObscured)
        }
        .task { whatsNew.appeared() }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await environment.notifications.refreshCount(userID: user.id)
            await environment.push.refresh()
            await refreshActivity(activity)
        }
        .task { await activity.followChanges() }
        .task(id: home.episodesWaiting) { await environment.glance.sync(home) }
        .task(id: home.trackedShows) { await environment.glance.sync(home) }
        .onContinueUserActivity(ShowHandoff.activityType) { activity in
            if let route = ShowHandoff.route(from: activity) { environment.routes.openOnHome(route) }
        }
        .onOpenURL { url in
            if let show = GlanceLink.show(from: url) {
                environment.routes.openOnHome(ShowRoute(id: show.id, name: show.name, posterPath: show.posterPath))
            }
        }
        .onChange(of: routes.selectedTab) { _, tab in
            if tab == .activity { activity.beginVisit() }
        }
        .onChange(of: activity.newCount) { _, count in
            if count > 0, routes.selectedTab == .activity { activity.markSeen() }
        }
    }

    /// Reads the group feed when the app comes forward, so the tab's badge counts what arrived while it was away.
    private func refreshActivity(_ activity: ActivityModel) async {
        if activity.phase.needsLoad {
            await activity.load()
        } else {
            await activity.refresh()
        }
    }

    private var bell: NotificationsBellButton {
        NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    }
}

#Preview {
    MainTabView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
}
