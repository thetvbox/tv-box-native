import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome
import TVBoxSearch

/// Home before there's an account: the same greeting, over popular shows to start with.
struct VisitorHomeView: View {
    let data: DataServices
    let routes: AppRoutes
    let gate: AccountGate
    @State private var stack: PeopleStack
    @Namespace private var zoom

    init(data: DataServices, routes: AppRoutes, gate: AccountGate) {
        self.data = data
        self.routes = routes
        self.gate = gate
        _stack = State(initialValue: PeopleStack(routes: routes, path: \.homePath))
    }

    var body: some View {
        @Bindable var routes = routes
        let trending = data.members.trending(for: AppUser.visitor.id)
        let library = data.members.library(for: AppUser.visitor.id)
        NavigationStack(path: $routes.homePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
                    HomeGreeting(greeting: .current())
                    FirstShows(model: trending, library: library, zoom: zoom) { show in
                        await library.startWatching(show)
                    } onFind: {
                        routes.selectedTab = .search
                    } onImport: {
                        gate.ask()
                    }
                }
                .padding(.top, Metrics.spacingXSmall)
                .padding(.bottom, Metrics.spacingLarge)
            }
            .navigationTitle("Home")
            .titleBesideButtons()
            .accessibilityIdentifier(AccessibilityID.Home.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Sign In") { gate.ask() }
                        .accessibilityIdentifier(AccessibilityID.Visitor.signInBar)
                }
            }
            .pullToRefresh { await trending.refresh() }
            .peopleDestinations(user: .visitor, data: data, zoom: zoom)
        }
        .environment(\.peopleStack, stack)
    }
}

#Preview {
    let environment = PreviewSamples.environment(.browsing)
    VisitorHomeView(data: environment.visitor, routes: environment.routes, gate: environment.gate)
}
