import Foundation
import TVBoxData

/// What the member can change before anything is saved: which show it is, which seasons they've seen, or that it's for later.
public extension ImportModel {
    /// Reads a show's episodes again as one of the other shows its name could mean.
    func choose(_ alternative: ShowRef, for show: ReviewedShow) async {
        guard var chosen = await resolver.review(show.claims, asShow: alternative.id) else {
            problem = String(localized: "TV Box couldn't load \(alternative.name). Try again.", bundle: .module)
            return
        }
        // Taken after the wait, so anything changed or started over meanwhile stands.
        guard case let .reviewing(review) = phase else { return }
        chosen.isPictured = show.isPictured
        phase = .reviewing(review.replacing(show.id, with: chosen))
    }

    /// Loads a show's episodes ahead of its seasons being picked, so each pick shows at once.
    func prepareSeasons(of show: ReviewedShow) async {
        let wanted = Set(show.seasons.map(\.number)).subtracting(everyEpisode[show.id, default: [:]].keys)
        guard !wanted.isEmpty else { return }
        let loaded = await resolver.speller.seasons(wanted, of: show.match)
        everyEpisode[show.id, default: [:]].merge(loaded) { _, new in new }
    }

    /// Brings in every aired episode of these seasons and no others, keeping dates already read, or nothing unless all of them loaded.
    func setSeasons(_ seasons: Set<Int>, of show: ReviewedShow) async {
        await prepareSeasons(of: show)
        guard case let .reviewing(review) = phase else { return }
        let loaded = everyEpisode[show.id, default: [:]]
        guard seasons.isSubset(of: loaded.keys) else {
            problem = String(localized: "TV Box couldn't load the seasons of \(show.show.name). Try again.", bundle: .module)
            return
        }
        let chosen = seasons.sorted().flatMap { loaded[$0] ?? [] }
        phase = .reviewing(review.replacing(show.id, with: show.with(episodes: chosen)))
    }

    /// Adds every aired episode of these shows.
    func addAllEpisodes(of shows: [ReviewedShow]) async {
        for show in shows { await setSeasons(Set(show.seasons.map(\.number)), of: show) }
    }

    /// Keeps these shows for the watchlist instead, with nothing marked watched.
    func saveForLater(_ shows: [ReviewedShow]) {
        for show in shows {
            guard let review else { return }
            phase = .reviewing(review.replacing(show.id, with: show.forLater))
        }
    }

    /// Keeps an unclear match as it is, once the member has looked.
    func confirm(_ show: ReviewedShow) {
        guard let review else { return }
        phase = .reviewing(review.replacing(show.id, with: show.confirmed))
    }

    /// Leaves a show out of the import.
    func remove(_ show: ReviewedShow) {
        guard let review else { return }
        phase = .reviewing(review.removing(show.id))
    }

    /// TMDB's shows by a name, for one the import missed or got wrong.
    func search(_ name: String) async throws -> [TmdbShowSummary] {
        try await resolver.matcher.tmdb.searchShows(query: name)
    }

    /// Adds a show found by hand, with whatever was watched under the name it stands for.
    func add(_ show: ShowRef, for name: MissingShow? = nil) async {
        guard let match = await resolver.matcher.matched(id: show.id) else {
            problem = String(localized: "TV Box couldn't load \(show.name). Try again.", bundle: .module)
            return
        }
        let claims = name?.claims ?? [WatchClaim(title: show.name, span: .unspecified)]
        let read = await resolver.review(claims, as: match)
        guard case let .reviewing(review) = phase else { return }
        phase = .reviewing(review.adding(read.with(episodes: read.episodes + (name?.episodes ?? [])), for: name))
    }

    func dismissProblem() {
        problem = nil
    }
}
