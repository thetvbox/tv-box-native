import Foundation
import Observation
import TVBoxData

/// A show TMDB recommends from the member's favorites, with the favorite it came from and, where Apple Intelligence can, a line why.
public nonisolated struct Pick: Identifiable, Equatable, Sendable {
    public let show: TmdbShowSummary
    /// The loved show that led to it.
    public let because: ShowRef
    /// One line on why, written on the device; nil until written, or where it can't be.
    public var reason: String?

    public var id: Int { show.id }
}

/// Writes one line on why a pick suits the member, from what TMDB says about it; Apple Intelligence in the app.
public protocol PickReasonWriter: Sendable {
    func reason(for pick: String, about overview: String, genres: [String], because favorite: String) async -> String?
}

/// Picks for You: TMDB's strongest recommendations across the member's favorites, minus what they track; the model only explains.
@MainActor
@Observable
public final class PicksModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?
    /// Everything ranked, before leaving out what the member has said no to since.
    private var found: [Pick] = []
    @ObservationIgnored private let tmdb: any TmdbService
    @ObservationIgnored private let library: UserLibrary
    @ObservationIgnored private let writer: (any PickReasonWriter)?

    public init(services: SearchServices, library: UserLibrary, writer: (any PickReasonWriter)?) {
        tmdb = services.tmdb
        self.library = library
        self.writer = writer
    }

    /// The picks to show: a show the member said they're not interested in leaves at once, and comes back if they undo.
    public var picks: [Pick] {
        found.filter { !library.dismissed.contains(showID: $0.id) }
    }

    /// Never suggests the show again, with an undo; it's the same "not for me" the rest of the app keeps.
    public func notInterested(_ pick: Pick) async {
        let message = String(localized: "Won't Suggest \(pick.show.name) Again", bundle: .module)
        let row = ShowDismissed.draft(userID: library.userID, showID: pick.id, at: .now)
        errorMessage = await library.dismissed.save(row, undoMessage: message) ? nil : library.dismissed.errorMessage
    }

    public func dismissError() {
        errorMessage = nil
    }

    /// Reads the member's favorites and what TMDB recommends from them, then writes each pick's line.
    public func load() async {
        guard phase != .loading else { return }
        phase = .loading
        await library.loadStatuses()
        await library.watched.loadSummaries()
        let seeds = favorites()
        let tmdb = tmdb
        let recommended = await boundedResults(for: seeds.map(\.show.id)) { id in try? await tmdb.recommendations(showID: id) }
        found = Self.ranked(seeds: seeds, recommended: recommended, tracked: trackedIDs())
        phase = .loaded
        await writeReasons()
    }

    /// The member's best-rated shows, else the ones they've watched most, each weighted by how much they liked it.
    private func favorites() -> [Favorite] {
        let loved = library.ratings.rows.filter { $0.rating >= PicksConstants.lovedRating }
            .sorted { $0.rating > $1.rating }
            .prefix(PicksConstants.favorites)
            .map { Favorite(show: ShowRef(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath), weight: $0.rating) }
        guard loved.isEmpty else { return Array(loved) }
        return library.watched.summaries.sorted { $0.watchedCount > $1.watchedCount }
            .prefix(PicksConstants.favorites)
            .map { Favorite(show: ShowRef(id: $0.showID, name: $0.showName, posterPath: $0.showPosterPath), weight: 1) }
    }

    private func trackedIDs() -> Set<Int> {
        Set(library.ratings.rows.map(\.showID) + library.watchlist.rows.map(\.showID) + library.started.rows.map(\.showID)
            + library.dismissed.rows.map(\.showID) + library.dropped.rows.map(\.showID) + library.watched.summaries.map(\.showID))
    }

    /// Each recommendation scores its favorite's weight, more the higher it's listed; shows several favorites point to rise.
    static func ranked(seeds: [Favorite], recommended: [Int: [TmdbShowSummary]], tracked: Set<Int>) -> [Pick] {
        var scores: [Int: Scored] = [:]
        for seed in seeds {
            for (place, show) in (recommended[seed.show.id] ?? []).enumerated() where !tracked.contains(show.id) {
                let points = seed.weight / Double(place + PicksConstants.placeOffset)
                var entry = scores[show.id] ?? Scored(show: show, because: seed.show)
                entry.score += points
                if points > entry.best {
                    entry.because = seed.show
                    entry.best = points
                }
                scores[show.id] = entry
            }
        }
        return scores.values.sorted { ($0.score, $1.show.name) > ($1.score, $0.show.name) }
            .prefix(PicksConstants.picks)
            .map { Pick(show: $0.show, because: $0.because, reason: nil) }
    }

    /// Asks the writer for each pick's line, from TMDB's own description of it, one at a time so they appear in order.
    private func writeReasons() async {
        guard let writer else { return }
        for pick in picks {
            guard let detail = try? await tmdb.showDetail(id: pick.id), let overview = detail.overview, !overview.isEmpty,
                  let line = await writer.reason(for: pick.show.name, about: overview, genres: detail.genres.map(\.name),
                                                 because: pick.because.name),
                  let index = found.firstIndex(where: { $0.id == pick.id }) else { continue }
            found[index].reason = line
        }
    }
}

/// A recommended show's running score, and the favorite that counted most toward it.
private nonisolated struct Scored {
    let show: TmdbShowSummary
    var because: ShowRef
    var score = 0.0
    var best = 0.0
}

/// A show the member loves, and how much.
nonisolated struct Favorite: Sendable {
    let show: ShowRef
    let weight: Double
}

nonisolated enum PicksConstants {
    /// Four stars and up counts as loved.
    static let lovedRating = 4.0
    static let favorites = 5
    static let picks = 12
    /// A show first on a favorite's list counts in full, the second half as much, and so on.
    static let placeOffset = 1
}
