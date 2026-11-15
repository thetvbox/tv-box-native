import TVBoxAuth
import TVBoxCore
import TVBoxHome
import TVBoxIntents

/// Siri, Shortcuts, Spotlight, and the widgets reach the signed-in member's Home through this; it runs in the app.
@MainActor
final class AppWatchNext: WatchNextService {
    private let environment: AppEnvironment

    init(environment: AppEnvironment) {
        self.environment = environment
    }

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

    /// The member's Home, once the session launched in the background has been read.
    private func home() async throws -> HomeModel {
        if environment.authModel.phase == .loading { await environment.authModel.resolveAccount() }
        guard case .ready(let user) = environment.authModel.phase else { throw WatchNextError.signedOut }
        return environment.data.members.home(for: user.id)
    }
}
