import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxShell

/// The signed-in app: Home, Activity, Search, and Profile in a Liquid Glass tab bar.
struct MainTabView: View {
    let user: AppUser
    let authModel: AuthModel
    let appearance: AppearanceStore
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: ShellViewConstants.Symbol.home, value: AppTab.home) {
                HomeView(user: user)
            }
            Tab("Activity", systemImage: ShellViewConstants.Symbol.activity, value: AppTab.activity) {
                ActivityView()
            }
            Tab("Profile", systemImage: ShellViewConstants.Symbol.profile, value: AppTab.profile) {
                ProfileView(user: user, authModel: authModel, appearance: appearance)
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

#Preview {
    MainTabView(user: AppUser.sample(), authModel: AuthModel(), appearance: AppearanceStore())
}
