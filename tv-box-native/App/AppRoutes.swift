import Foundation
import Observation
import TVBoxData
import TVBoxIntents
import TVBoxSearch

/// Where the signed-in app is: the tab, Home's and Search's pages, which outlive the app lock, and the sheets a push can open.
@MainActor
@Observable
final class AppRoutes {
    var selectedTab: AppTab = .home
    var homePath: [PeopleRoute] = []
    var searchPath: [ShowRoute] = []
    var activityPath: [PeopleRoute] = []
    var profilePath: [PeopleRoute] = []
    var searchQuery = ""
    var searchTokens: [SearchFacet] = []
    var showingNotifications = false
    var notificationsPath: [PeopleRoute] = []
    var showingSettings = false
    /// Import, when it's open over the app: from Search, or with files another app handed over.
    var importing: ImportRequest?
    @ObservationIgnored private var arriving: [URL] = []
    @ObservationIgnored private var gathering: Task<Void, Never>?

    /// Whether the member is on Home's front page with nothing over it, a natural moment to ask something.
    var isAtRest: Bool {
        selectedTab == .home && homePath.isEmpty && !showingNotifications && !showingSettings && importing == nil
    }

    /// Opens the notifications sheet, on the page a tapped push is about when there is one.
    func openNotifications(at route: PeopleRoute? = nil) {
        showingSettings = false
        notificationsPath = route.map { [$0] } ?? []
        showingNotifications = true
    }

    /// Opens the show a widget links to, such as `tvbox://show?id=95396&name=Severance`, or a file shared from another app.
    func openLink(_ url: URL) {
        if url.isFileURL { return receive(url) }
        guard let show = GlanceLink.show(from: url) else { return }
        openOnHome(ShowRoute(id: show.id, name: show.name, posterPath: show.posterPath))
    }

    /// Gathers files shared together, which arrive one by one, into a single import.
    private func receive(_ file: URL) {
        arriving.append(file)
        gathering?.cancel()
        gathering = Task {
            try? await Task.sleep(for: ImportRequest.gatheringTime)
            guard !Task.isCancelled else { return }
            showingNotifications = false
            showingSettings = false
            importing = ImportRequest(files: arriving)
            arriving = []
        }
    }

    /// Opens the show the member was looking at on another device.
    func continueHandoff(_ activity: NSUserActivity) {
        if let route = ShowHandoff.route(from: activity) { openOnHome(route) }
    }

    /// Opens Search filtered to one genre, from anywhere in the app.
    func browse(_ genre: TmdbGenre) {
        showingNotifications = false
        showingSettings = false
        searchQuery = ""
        searchTokens = [.genre(genre)]
        searchPath = []
        selectedTab = .search
    }

    /// Opens the top of the Activity feed, as the weekly digest does.
    func openActivity() {
        showingNotifications = false
        showingSettings = false
        activityPath = []
        selectedTab = .activity
    }

    /// Opens a show on Home, from anywhere in the app.
    func openOnHome(_ route: ShowRoute) {
        showingNotifications = false
        showingSettings = false
        selectedTab = .home
        homePath = [.show(route)]
    }
}
