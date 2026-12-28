import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// The app before there's an account: shows to browse, search, and open like a member, and what Activity and Profile are for.
struct VisitorTabView: View {
    let environment: AppEnvironment

    var body: some View {
        @Bindable var routes = environment.routes
        TabView(selection: $routes.selectedTab) {
            Tab("Home", systemImage: ShellViewConstants.Symbol.home, value: AppTab.home) {
                VisitorHomeView(data: environment.visitor, routes: routes, gate: environment.gate)
            }
            Tab("Activity", systemImage: ShellViewConstants.Symbol.activity, value: AppTab.activity) {
                VisitorPage(
                    title: "Activity", heading: "See What Friends Watch", systemImage: ActivityViewConstants.Symbol.empty,
                    description: Text("Sign in to follow people you know. What they watch, finish, and rate shows up here."),
                    gate: environment.gate
                )
            }
            Tab("Profile", systemImage: ShellViewConstants.Symbol.profile, value: AppTab.profile) {
                VisitorPage(
                    title: "Profile", heading: "Everything You've Watched", systemImage: VisitorViewConstants.Symbol.profile,
                    description: Text("Sign in to keep your diary, ratings, lists, and hours watched here."), gate: environment.gate
                )
            }
            Tab(value: AppTab.search, role: .search) {
                SearchView(user: .visitor, data: environment.visitor, routes: routes)
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .minimizesTabBarOnScroll()
        .environment(\.appRoutes, routes)
        .asksForAccount()
        .environment(\.visit, environment.visit)
        .allowsHitTesting(!environment.gate.isLeaving)
        .onAppear { environment.gate.returned() }
        // A link to someone's profile takes an account, and opens it once there is one.
        .onChange(of: routes.activityPath, initial: true) { _, path in
            if !path.isEmpty { environment.gate.ask() }
        }
    }
}

/// What a tab that's all about you holds once you have an account, with the way to get one.
private struct VisitorPage: View {
    let title: LocalizedStringKey
    let heading: LocalizedStringKey
    let systemImage: String
    let description: Text
    let gate: AccountGate

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(heading, systemImage: systemImage)
            } description: {
                description.foregroundStyle(Palette.secondaryText)
            } actions: {
                Button("Sign In") { gate.ask() }
                    .prominentActionStyle()
                    .accessibilityIdentifier(AccessibilityID.Visitor.signIn)
            }
            .background(Palette.groupedBackground)
            .navigationTitle(title)
            .titleBesideButtons()
        }
    }
}

#Preview {
    VisitorTabView(environment: PreviewSamples.environment(.browsing))
}
