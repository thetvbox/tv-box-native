import Foundation
import os

/// Each show's IMDb and Rotten Tomatoes scores, put together from every service that knows them and kept for the session.
public nonisolated final class ScoreBook: Sendable {
    private let trakt: any TraktService
    private let omdb: any OmdbService
    private let tomatoes: any RottenTomatoesPages
    private let read = OSAllocatedUnfairLock(initialState: [Int: ExternalRatings]())

    public init(trakt: any TraktService, omdb: any OmdbService, tomatoes: any RottenTomatoesPages) {
        self.trakt = trakt
        self.omdb = omdb
        self.tomatoes = tomatoes
    }

    /// The show's scores, if they were read this session.
    public func known(showID: Int) -> ExternalRatings? {
        read.withLock { $0[showID] }
    }

    /// The show's scores as each service answers, so the quickest shows at once and a slow one only fills in what's missing.
    public func readings(of show: TmdbShowDetail) -> AsyncStream<ExternalRatings> {
        let imdbID = show.externalIDs?.imdbID
        let wikidataID = show.externalIDs?.wikidataID
        return AsyncStream { continuation in
            let task = Task {
                await withTaskGroup(of: ScoreAnswer.self) { group in
                    group.addTask { [trakt] in ScoreAnswer(source: .trakt, scores: await trakt.scores(imdbID: imdbID)) }
                    group.addTask { [omdb] in ScoreAnswer(source: .omdb, scores: await omdb.externalRatings(imdbID: imdbID)) }
                    group.addTask { [tomatoes] in
                        let page = await tomatoes.page(wikidataID: wikidataID)
                        return ScoreAnswer(source: .wikidata, scores: page.map { ExternalRatings(rottenTomatoesPage: $0) })
                    }
                    var answers: [ScoreSource: ExternalRatings] = [:]
                    for await answer in group where answer.scores != nil {
                        answers[answer.source] = answer.scores
                        continuation.yield(keep(answers, for: show.id))
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Reads the scores of shows not read yet, so their pages open with them.
    public func readAhead(_ shows: [TmdbShowDetail]) async {
        let missing = Dictionary(shows.filter { known(showID: $0.id) == nil }.map { ($0.id, $0) }) { first, _ in first }
        _ = await boundedResults(for: Array(missing.keys)) { id -> Bool? in
            guard let show = missing[id] else { return nil }
            for await _ in self.readings(of: show) {}
            return true
        }
    }

    /// Puts the answers so far together, the best source first, and keeps what was known for anything still missing.
    private func keep(_ answers: [ScoreSource: ExternalRatings], for showID: Int) -> ExternalRatings {
        read.withLock { known in
            let merged = ScoreSource.allCases.reduce(ExternalRatings()) { $0.filled(from: answers[$1]) }.filled(from: known[showID])
            known[showID] = merged
            return merged
        }
    }
}

/// Where scores come from, the one to believe first at the top.
private nonisolated enum ScoreSource: CaseIterable, Sendable {
    case trakt
    case omdb
    case wikidata
}

private nonisolated struct ScoreAnswer: Sendable {
    let source: ScoreSource
    let scores: ExternalRatings?
}
