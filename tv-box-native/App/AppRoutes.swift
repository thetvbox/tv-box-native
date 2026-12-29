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
    var searchPath: [PeopleRoute] = []
    var activityPath: [PeopleRoute] = []
    var profilePath: [PeopleRoute] = []
    var searchQuery = ""
    var searchTokens: [SearchFacet] = []
    var showingNotifications = false
    var notificationsPath: [PeopleRoute] = []
    var showingSettings = false {
        didSet { if !showingSettings { settingsPath = [] } }
    }
    /// The page open in Settings.
    var settingsPath: [SettingsPage] = []
    /// Import, when it's open over the app: with files another app handed over.
    var importing: ImportRequest? {
        didSet { if importing == nil { openWaitingNotifications() } }
    }
    /// Whether that import has something to lose, so a tapped push or widget opens its page behind it instead of closing it.
    var importHoldsWork = false
    /// Whether the notifications were asked for while an import was being reviewed, to open once it closes.
    @ObservationIgnored private var notificationsWait = false
    @ObservationIgnored private var arriving: [URL] = []
    @ObservationIgnored private var gathering: Task<Void, Never>?

    /// Whether the member is on Home's front page with nothing over it, a natural moment to ask something.
    var isAtRest: Bool {
        selectedTab == .home && homePath.isEmpty && !showingNotifications && !showingSettings && importing == nil
    }

    /// Whose profile a link asked for, waiting to open once there's an account and nothing else to answer.
    var personToOpen: String? {
        guard case .username(let name) = activityPath.last else { return nil }
        return name
    }

    /// Opens the notifications sheet, on the page a tapped push is about when there is one.
    func openNotifications(at route: PeopleRoute? = nil) {
        closeSheets()
        notificationsPath = route.map { [$0] } ?? []
        if importing == nil { showingNotifications = true } else { notificationsWait = true }
    }

    /// Opens Settings on its notifications, as iOS's own notification settings ask for.
    func openNotificationSettings() {
        closeSheets()
        guard importing == nil else { return }
        settingsPath = [.notifications]
        showingSettings = true
    }

    /// Puts everything back where a launch starts, as signing out does.
    func reset() {
        importHoldsWork = false
        notificationsWait = false
        closeSheets()
        selectedTab = .home
        homePath = []
        searchPath = []
        activityPath = []
        profilePath = []
        notificationsPath = []
        searchQuery = ""
        searchTokens = []
    }

    /// Closes whatever is open over the tabs, except an import with something to lose.
    private func closeSheets() {
        showingNotifications = false
        showingSettings = false
        if !importHoldsWork { importing = nil }
    }

    private func openWaitingNotifications() {
        importHoldsWork = false
        guard notificationsWait else { return }
        notificationsWait = false
        showingNotifications = true
    }

    /// Opens a widget's show, such as `tvbox://show?id=95396&name=Severance`, a shared link to a show or a person, or a shared file.
    func openLink(_ url: URL) {
        if url.isFileURL { return receive(url) }
        if let show = GlanceLink.show(from: url) { return openOnHome(ShowRoute(show.ref)) }
        switch WebLink(url) {
        case .showPage(let id): openOnHome(ShowRoute(id: id, name: "", posterPath: nil))
        case .profilePage(let username): openPerson(username)
        case nil: return
        }
    }

    /// Opens someone's profile over Activity, where the people followed are; kept until sign-in when nobody's signed in yet.
    func openPerson(_ username: String) {
        closeSheets()
        selectedTab = .activity
        activityPath = [.username(username)]
    }

    /// Gathers files shared together, which arrive one by one, into a single import.
    private func receive(_ file: URL) {
        arriving.append(file)
        gathering?.cancel()
        gathering = Task {
            try? await Task.sleep(for: ImportRequest.gatheringTime)
            guard !Task.isCancelled else { return }
            closeSheets()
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
        closeSheets()
        searchQuery = ""
        searchTokens = [.genre(genre)]
        searchPath = []
        selectedTab = .search
    }

    /// Opens the top of the Activity feed, as the weekly digest does.
    func openActivity() {
        closeSheets()
        activityPath = []
        selectedTab = .activity
    }

    /// Comes back to the show someone signed in for: on the page they left it on, or over whatever they found it from.
    func comeBack(to show: ShowRef) {
        let path: ReferenceWritableKeyPath<AppRoutes, [PeopleRoute]> = selectedTab == .search ? \.searchPath : \.homePath
        if case .show(let open) = self[keyPath: path].last, open.id == show.id { return }
        self[keyPath: path].append(.show(ShowRoute(show)))
    }

    /// Opens Home's front page, as an alert about several shows does.
    func openHome() {
        closeSheets()
        selectedTab = .home
        homePath = []
    }

    /// Opens a show on Home, from anywhere in the app.
    func openOnHome(_ route: ShowRoute) {
        closeSheets()
        selectedTab = .home
        homePath = [.show(route)]
    }
}
