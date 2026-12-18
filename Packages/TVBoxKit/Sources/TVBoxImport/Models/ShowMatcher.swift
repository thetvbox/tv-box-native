import Foundation
import TVBoxData

/// A show from another tracker found on TMDB, with what TV Box stores beside each episode.
public nonisolated struct MatchedShow: Equatable, Sendable {
    public let show: ShowRef
    public let totalEpisodes: Int?
}

/// Finds each imported show on TMDB: by its TMDB id, else its TVDB id, else a search for its exact title.
public nonisolated struct ShowMatcher: Sendable {
    let tmdb: any TmdbService

    public init(tmdb: any TmdbService) {
        self.tmdb = tmdb
    }

    /// Every show that could be found, a few at a time; shows TMDB doesn't know are left out.
    public func match(_ shows: [ImportedShowID]) async -> [ImportedShowID: MatchedShow] {
        await boundedResults(for: shows) { show in await match(show) }
    }

    private func match(_ show: ImportedShowID) async -> MatchedShow? {
        guard let id = await tmdbID(of: show), let detail = try? await tmdb.showDetail(id: id) else { return nil }
        return MatchedShow(show: detail.ref, totalEpisodes: detail.numberOfEpisodes)
    }

    private func tmdbID(of show: ImportedShowID) async -> Int? {
        if let id = show.tmdb { return id }
        if let tvdb = show.tvdb, let found = try? await tmdb.findShow(tvdbID: tvdb) { return found.id }
        guard !show.title.isEmpty, let results = try? await tmdb.searchShows(query: show.title) else { return nil }
        return results.first { $0.name.compare(show.title, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }?.id
    }
}
