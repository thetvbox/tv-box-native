import Foundation
import TVBoxData

/// Orders candidates by how well they suit the member and how current they are, as they've tuned it, then says why each was picked.
nonisolated struct PickRanking {
    let taste: PickTaste
    let tuning: PicksTuning
    /// Every kind of show by name.
    let names: [Int: String]
    let tracked: Set<Int>
    /// The first days, as TMDB writes them, that count as new and as current.
    private let newSince: String
    private let currentSince: String

    init(taste: PickTaste, tuning: PicksTuning, names: [Int: String], tracked: Set<Int>, now: Date) {
        self.taste = taste
        self.tuning = tuning
        self.names = names
        self.tracked = tracked
        newSince = Self.day(PicksConstants.newDays, before: now)
        currentSince = Self.day(PicksConstants.currentDays, before: now)
    }

    private static func day(_ days: Double, before now: Date) -> String {
        now.addingTimeInterval(-days * DataLimits.secondsPerDay).formatted(.iso8601.year().month().day())
    }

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
        case .new: return began(since: newSince, show)
        case .current: return heat(candidate) > 0 || began(since: currentSince, show)
        }
    }

    private func began(since day: String, _ show: TmdbShowSummary) -> Bool {
        show.firstAirDate.map { $0 >= day } ?? false
    }

    private func score(_ candidate: PickCandidate) -> Double {
        let likings = candidate.kinds.map(liking).sorted(by: >)
        let best = likings.first ?? 0
        let average = likings.isEmpty ? 0 : likings.reduce(0, +) / Double(likings.count)
        let match = best * PicksConstants.bestGenreShare + average * (1 - PicksConstants.bestGenreShare)
            + min(likings.last ?? 0, 0)
        let kinship = min(candidate.links.reduce(0) { $0 + $1.points }, 1)
        var score = match * PicksConstants.tasteCounts + heat(candidate) + kinship * PicksConstants.kinshipCounts
        if began(since: newSince, candidate.show) { score += PicksConstants.newBonus }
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
        return began(since: newSince, candidate.show) ? .new : nil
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
