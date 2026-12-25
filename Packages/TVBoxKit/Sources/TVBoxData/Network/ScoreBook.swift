import Foundation
import os

/// Each show's IMDb and Rotten Tomatoes scores from Trakt, kept for the session.
public nonisolated final class ScoreBook: Sendable {
    private let trakt: any TraktService
    private let kept = OSAllocatedUnfairLock(initialState: [Int: ExternalRatings]())

    public init(trakt: any TraktService) {
        self.trakt = trakt
    }

    /// The show's scores, if they were read this session.
    public func known(showID: Int) -> ExternalRatings? {
        kept.withLock { $0[showID] }
    }

    /// Reads the show's scores again; what was known stays when they can't be read.
    public func read(_ show: TmdbShowDetail) async -> ExternalRatings? {
        guard let scores = await trakt.scores(imdbID: show.externalIDs?.imdbID) else { return known(showID: show.id) }
        kept.withLock { $0[show.id] = scores }
        return scores
    }

    /// Reads the scores of shows not read yet, so their pages open with them.
    public func readAhead(_ shows: [TmdbShowDetail]) async {
        let missing = Dictionary(shows.filter { known(showID: $0.id) == nil }.map { ($0.id, $0) }) { first, _ in first }
        _ = await boundedResults(for: Array(missing.keys)) { id -> ExternalRatings? in
            guard let show = missing[id] else { return nil }
            return await self.read(show)
        }
    }
}
