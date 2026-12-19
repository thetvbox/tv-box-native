import Foundation
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxHome
import TVBoxIntents
import TVBoxProfile

/// Siri, Shortcuts, Spotlight, and the widgets reach the signed-in member's Home through this; it runs in the app.
@MainActor
final class AppWatchNext: WatchNextService {
    private let environment: AppEnvironment

    init(environment: AppEnvironment) {
        self.environment = environment
    }

    // periphery:ignore - TMDB for Visual Intelligence's searches, which build only for devices the scan doesn't see
    var tmdb: any TmdbService { environment.data.members.tmdb }

    func upNext() async throws -> [WaitingEpisode] {
        try await home().waitingEpisodes()
    }

    func trackedShows() async throws -> [ShowEntity] {
        let home = try await home()
        await home.load()
        return home.trackedShows
    }

    func markNextWatched(_ show: ShowEntity) async throws -> MarkedEpisode {
        let home = try await home()
        let marked = try await home.logNextEpisode(of: show)
        await environment.glance.sync(home)
        return marked
    }

    func markWatched(_ show: ShowEntity, season: Int, number: Int) async throws -> MarkedEpisode {
        let home = try await home()
        let marked = try await home.logEpisode(of: show, season: season, number: number)
        await environment.glance.sync(home)
        return marked
    }

    func open(_ show: ShowEntity) async {
        environment.routes.openOnHome(ShowRoute(id: show.id, name: show.name, posterPath: show.posterPath))
    }

    func show(id: Int) async throws -> ShowEntity? {
        try await home().showEntity(id: id)
    }

    func addToWatchlist(_ show: ShowEntity) async throws -> Bool {
        let home = try await home()
        let added = try await home.addToWatchlist(show)
        await environment.glance.sync(home)
        return added
    }

    func watchTime(_ period: WatchTimePeriod) async throws -> WatchTimeSummary {
        let profile = environment.data.members.profile(for: try await signedInUser().id)
        await profile.load()
        let breakdown = profile.watchTime()
        let year = period.year(now: .now)
        let total = breakdown.total(for: year.map(WatchTimeScope.year) ?? .allTime)
        return WatchTimeSummary(episodes: total.episodes, minutes: total.minutes, year: year)
    }

    /// The member's Home, once the session launched in the background has been read.
    private func home() async throws -> HomeModel {
        environment.data.members.home(for: try await signedInUser().id)
    }

    private func signedInUser() async throws -> AppUser {
        if environment.authModel.phase == .loading { await environment.authModel.resolveAccount() }
        guard case .ready(let user) = environment.authModel.phase else { throw WatchNextError.signedOut }
        return user
    }
}
