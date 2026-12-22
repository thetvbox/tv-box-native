import Foundation
import TVBoxData

/// Orders candidates by how well they suit the member and how current they are, as they've tuned it, then says why each was picked.
nonisolated struct PickRanking {
    let taste: PickTaste
    let tuning: PicksTuning
    /// Every kind of show by name.
    let names: [Int: String]
    let tracked: Set<Int>
    let now: Date

    func picks(from candidates: [PickCandidate]) -> [Pick] {
        let scored = candidates.filter(fits).map { (candidate: $0, score: score($0)) }
            .sorted { ($0.score, $1.candidate.show.id) > ($1.score, $0.candidate.show.id) }
        return varied(Array(scored.prefix(PicksConstants.longList)))
    }

    /// Leaves out what the member tracks, what isn't new enough or on their services, and news or kids' shows unless they watch those.
    private func fits(_ candidate: PickCandidate) -> Bool {
        let show = candidate.show
        guard !tracked.contains(show.id), !(tuning.lessLike + tuning.moreLike).contains(where: { $0.id == show.id }) else { return false }
        if !tuning.services.isEmpty, tuning.services.isDisjoint(with: candidate.services) { return false }
        let niche = candidate.kinds.intersection(PicksConstants.nicheGenres)
        guard niche.allSatisfy({ tuning.level(of: $0) == .more || taste.genres[$0, default: 0] >= PicksConstants.likedGenre }) else {
            return false
        }
        switch tuning.age {
        case .any: return true
        case .new: return began(within: PicksConstants.newDays, show)
        case .current: return heat(candidate) > 0 || began(within: PicksConstants.currentDays, show)
        }
    }

    private func began(within days: Double, _ show: TmdbShowSummary) -> Bool {
        guard let date = show.firstAirDate, !date.isEmpty else { return false }
        let start = now.addingTimeInterval(-days * PicksConstants.secondsPerDay)
        return date >= start.formatted(.iso8601.year().month().day())
    }

    private func score(_ candidate: PickCandidate) -> Double {
        let likings = candidate.kinds.map(liking).sorted(by: >)
        let best = likings.first ?? 0
        let average = likings.isEmpty ? 0 : likings.reduce(0, +) / Double(likings.count)
        let match = best * PicksConstants.bestGenreShare + average * (1 - PicksConstants.bestGenreShare)
            + min(likings.last ?? 0, 0)
        let kinship = min(candidate.links.reduce(0) { $0 + $1.points }, 1)
        var score = match * PicksConstants.tasteCounts + heat(candidate) + kinship * PicksConstants.kinshipCounts
        if began(within: PicksConstants.newDays, candidate.show) { score += PicksConstants.newBonus }
        if let language = candidate.show.originalLanguage, !taste.languages.isEmpty, !taste.languages.contains(language) {
            score -= PicksConstants.unfamiliarLanguage
        }
        return score
    }

    /// How much the member wants a genre: what their watching says, raised or lowered by their tuning.
    private func liking(_ kind: Int) -> Double {
        let natural = taste.genres[kind, default: 0]
        return switch tuning.level(of: kind) {
        case .usual: natural
        case .more: max(natural, 0) + PicksConstants.tunedGenre
        case .less: min(natural, 0) - PicksConstants.tunedGenre
        }
    }

    /// How popular the show is right now, from 0 to a little over 1.
    private func heat(_ candidate: PickCandidate) -> Double {
        let charted = candidate.chart.map { 1 - Double($0.place - 1) * PicksConstants.chartDrop } ?? 0
        let trending = candidate.trending.map { PicksConstants.trendingTop - Double($0 - 1) * PicksConstants.trendingDrop } ?? 0
        let arriving = candidate.arriving == nil ? 0 : PicksConstants.arrivingHeat
        return max(charted, trending, arriving, 0) + Double(max(candidate.charts - 1, 0)) * PicksConstants.extraChart
    }

    /// Takes the best one at a time, each pick making others with the same show, genre, or service behind them wait a little longer.
    private func varied(_ scored: [(candidate: PickCandidate, score: Double)]) -> [Pick] {
        var waiting = scored.map { (pick: pick(from: $0.candidate), score: $0.score) }
        var picks: [Pick] = []
        while picks.count < PicksConstants.picks, !waiting.isEmpty {
            var best = waiting.startIndex
            var bestScore = -Double.infinity
            for index in waiting.indices {
                let score = waiting[index].score - picks.reduce(0) { $0 + sameness(waiting[index].pick, $1) }
                if score > bestScore {
                    best = index
                    bestScore = score
                }
            }
            picks.append(waiting.remove(at: best).pick)
        }
        return picks
    }

    private func sameness(_ pick: Pick, _ other: Pick) -> Double {
        var cost = 0.0
        if pick.link != nil, pick.link == other.link { cost += PicksConstants.sameLink }
        if pick.genres.first != nil, pick.genres.first == other.genres.first { cost += PicksConstants.sameGenre }
        if case let .chart(_, service) = pick.heat, case .chart(_, service) = other.heat { cost += PicksConstants.sameService }
        return cost
    }

    private func pick(from candidate: PickCandidate) -> Pick {
        let kinds = candidate.kinds.filter { names[$0] != nil }.sorted { (liking($0), $1) > (liking($1), $0) }
        return Pick(
            show: candidate.show, heat: heatFact(candidate), link: link(candidate, kinds: kinds), genres: kinds.compactMap { names[$0] }
        )
    }

    private func heatFact(_ candidate: PickCandidate) -> PickHeat? {
        if let chart = candidate.chart { return .chart(place: chart.place, service: chart.service) }
        if candidate.trending != nil { return .trending }
        if let service = candidate.arriving { return .arriving(service: service) }
        return began(within: PicksConstants.newDays, candidate.show) ? .new : nil
    }

    /// What was asked for comes first, then the watched show that counted most, then the genre they watch most.
    private func link(_ candidate: PickCandidate, kinds: [Int]) -> PickLink? {
        let strongest = candidate.links.max { $0.points < $1.points }?.signal
        if let strongest, strongest.isAsked { return .asked(strongest.show) }
        if let kind = kinds.first(where: { tuning.level(of: $0) == .more }), let name = names[kind] { return .askedGenre(name) }
        if let strongest { return .watched(strongest.show) }
        guard let kind = kinds.first, taste.genres[kind, default: 0] >= PicksConstants.likedGenre else { return nil }
        return names[kind].map(PickLink.genre)
    }
}

nonisolated enum PicksConstants {
    static let picks = 12
    /// How many of the best are compared for variety.
    static let longList = 60
    static let signals = 24
    static let seeds = 8
    static let topGenres = 3
    /// How many genres can be tuned before asking to see them all.
    static let mainGenres = 5
    /// How full the favorite genre's bar is, leaving room above it for one that's asked for.
    static let mostUntuned = 0.7
    /// How many of a service's newest arrivals are looked at.
    static let arrivals = 5
    /// Charted shows are small and mostly kept from the day before, so more are read at once than usual.
    static let chartReads = 12
    static let secondsPerDay: TimeInterval = 86_400

    // How much each show says about taste.
    static let half = 0.5
    static let halfLifeDays = 120.0
    static let oldestCounts = 0.15
    static let fullyWatched = 6.0
    static let middleRating = 2.5
    static let droppedWeight = -0.6
    static let askedWeight = 1.5
    static let dramaShare = 0.6
    static let likedGenre = 0.3

    // How much each part of a score counts.
    static let tasteCounts = 1.2
    static let bestGenreShare = 0.7
    static let kinshipCounts = 0.8
    static let placeDrop = 0.15
    static let chartDrop = 0.05
    static let extraChart = 0.1
    static let trendingTop = 0.85
    static let trendingDrop = 0.02
    static let arrivingHeat = 0.5
    static let newBonus = 0.3
    static let unfamiliarLanguage = 0.6
    /// More than the favorite genre and a place at the top of the charts together, so asking for a genre changes the first pick.
    static let tunedGenre = 2.25
    static let sameLink = 0.3
    static let sameGenre = 0.12
    static let sameService = 0.08

    static let newDays = 365.0
    static let currentDays = 900.0
    static let yearsBack = 2
    /// Kinds of show suggested only to people who watch them.
    static let nicheGenres: Set<Int> = [
        SearchVocabulary.Genre.news, SearchVocabulary.Genre.talk, SearchVocabulary.Genre.soap, SearchVocabulary.Genre.kids,
        SearchVocabulary.Genre.reality
    ]
}
