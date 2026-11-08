import SwiftUI
import TVBoxCore
import TVBoxNotifications
import TVBoxShell

/// The signed-in app: Home, Activity, Search, and Profile in a Liquid Glass tab bar, with the sheets any screen or push can open.
struct MainTabView: View {
    let user: AppUser
    let environment: AppEnvironment
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var routes = environment.routes
        TabView(selection: $routes.selectedTab) {
            Tab("Home", systemImage: ShellViewConstants.Symbol.home, value: AppTab.home) {
                HomeView(user: user, push: environment.push, bell: bell)
            }
            Tab("Activity", systemImage: ShellViewConstants.Symbol.activity, value: AppTab.activity) {
                ActivityView(bell: bell)
            }
            Tab("Profile", systemImage: ShellViewConstants.Symbol.profile, value: AppTab.profile) {
                ProfileView(user: user, routes: environment.routes)
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView(user: user, data: environment.data, routes: environment.routes)
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(isPresented: $routes.showingNotifications) {
            NotificationsListView(notifications: environment.notifications, userID: user.id)
                .privacyCovered(environment.appLock.isObscured)
        }
        .sheet(isPresented: $routes.showingSettings) {
            SettingsView(user: user, environment: environment)
                .privacyCovered(environment.appLock.isObscured)
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await environment.notifications.refreshCount(userID: user.id)
            await environment.push.refresh()
        }
    }

    private var bell: NotificationsBellButton {
        NotificationsBellButton(notifications: environment.notifications, routes: environment.routes)
    }
}

#Preview {
    MainTabView(user: AppUser.sample(), environment: AppEnvironment(mode: .uiTest(.ready)))
}
