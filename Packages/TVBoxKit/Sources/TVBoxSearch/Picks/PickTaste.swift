import Foundation
import TVBoxData

/// How much one show says about the member's taste: above zero for one they enjoyed, below for one they didn't.
nonisolated struct TasteSignal: Equatable, Sendable {
    let show: ShowRef
    var weight: Double
    /// The member asked for more or less like it, rather than watching it.
    var isAsked = false
}

/// What the member's shows say they like: genres from −1 to 1, the languages they watch in, and the shows to find more like.
nonisolated struct PickTaste: Equatable, Sendable {
    var genres: [Int: Double] = [:]
    var languages: Set<String> = []
    var seeds: [TasteSignal] = []

    init() {}

    /// Spreads each show's weight over its genres, then scales so the favorite genre is 1; Drama counts less, being on almost everything.
    init(signals: [TasteSignal], details: [Int: TmdbShowDetail]) {
        for signal in signals {
            guard let detail = details[signal.show.id], !detail.genres.isEmpty else { continue }
            let share = signal.weight / Double(detail.genres.count).squareRoot()
            for genre in detail.genres { genres[genre.id, default: 0] += share }
            if signal.weight > 0, let language = detail.originalLanguage { languages.insert(language) }
        }
        genres[SearchVocabulary.Genre.drama]? *= PicksConstants.dramaShare
        if let most = genres.values.max(), most > 0 { genres = genres.mapValues { max($0 / most, -1) } }
        seeds = Array(signals.filter { $0.weight > 0 }.prefix(PicksConstants.seeds))
    }

    /// The genres the member likes, most first.
    var favorites: [Int] {
        genres.filter { $0.value >= PicksConstants.likedGenre }.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map(\.key)
    }
}

extension UserLibrary {
    /// What the member's watching, ratings, saves, and drops say, strongest first; recent watching says more than old.
    func tasteSignals(tuning: PicksTuning, now: Date) -> [TasteSignal] {
        var signals: [Int: TasteSignal] = [:]
        func add(_ show: ShowRef, _ weight: Double) {
            signals[show.id, default: TasteSignal(show: show, weight: 0)].weight += weight
        }
        for summary in watched.summaries {
            let days = now.timeIntervalSince(summary.lastWatchedAt) / PicksConstants.secondsPerDay
            let faded = summary.lastWatchedAtUnknown ? 0 : pow(PicksConstants.half, days / PicksConstants.halfLifeDays)
            let recency = max(faded, PicksConstants.oldestCounts)
            let amount = min(Double(summary.watchedCount) / PicksConstants.fullyWatched, 1)
            add(ShowRef(id: summary.showID, name: summary.showName, posterPath: summary.showPosterPath), recency * amount)
        }
        for rating in ratings.rows {
            let liking = (rating.rating - PicksConstants.middleRating) / PicksConstants.middleRating
            add(ShowRef(id: rating.showID, name: rating.showName, posterPath: rating.showPosterPath), liking)
        }
        for drop in dropped.rows where signals[drop.showID] != nil { signals[drop.showID]?.weight = PicksConstants.droppedWeight }
        for id in tuning.ignored { signals[id] = nil }
        for show in tuning.moreLike { signals[show.id] = TasteSignal(show: show, weight: PicksConstants.askedWeight, isAsked: true) }
        for show in tuning.lessLike { signals[show.id] = TasteSignal(show: show, weight: -PicksConstants.askedWeight, isAsked: true) }
        return Array(signals.values.sorted { (abs($0.weight), $1.show.id) > (abs($1.weight), $0.show.id) }.prefix(PicksConstants.signals))
    }

    /// Every show the member has already watched, rated, saved, started, dropped, or turned down.
    var trackedShowIDs: Set<Int> {
        Set(ratings.rows.map(\.showID) + watchlist.rows.map(\.showID) + started.rows.map(\.showID)
            + dismissed.rows.map(\.showID) + dropped.rows.map(\.showID) + watched.summaries.map(\.showID))
    }
}
