import Foundation
import TVBoxData

/// A show that could be picked, with everything found out about how current it is and what leads to it.
nonisolated struct PickCandidate: Sendable {
    let show: TmdbShowSummary
    /// Its best place on a service's Top 10.
    var chart: (place: Int, service: String)?
    /// How many services' Top 10s it is on.
    var charts = 0
    var arriving: String?
    /// Its place among the week's trending shows.
    var trending: Int?
    /// The shows TMDB recommends it from, with how much each counts.
    var links: [(signal: TasteSignal, points: Double)] = []
    /// Its genres, and the themes such as Horror it turned up under.
    var kinds: Set<Int>
    /// The services it is known to be on.
    var services: Set<String> = []

    init(show: TmdbShowSummary) {
        self.show = show
        kinds = Set(show.genreIDs ?? [])
    }
}

/// Everything found for the picks before ranking; ranking it again for a new tuning needs nothing from the network.
nonisolated struct PickPool: Sendable {
    var sources = PickSources(trending: [], charts: [], genres: [], services: [])
    var taste = PickTaste()
    /// Charted shows read from TMDB, by id.
    var charted: [Int: TmdbShowSummary] = [:]
    /// What TMDB recommends from each seed, by the seed's id.
    var recommended: [Int: [TmdbShowSummary]] = [:]
    /// Shows found for the member's genres, or for something they tuned.
    var found: [PickRequest: [TmdbShowSummary]] = [:]

    /// Every candidate, each once, with all that is known about it.
    func candidates() -> [PickCandidate] {
        var tally = PickTally()
        for chart in sources.charts { count(chart, in: &tally) }
        for (index, show) in sources.trending.enumerated() { tally.note(show) { $0.trending = index + 1 } }
        for seed in taste.seeds {
            for (index, show) in (recommended[seed.show.id] ?? []).enumerated() {
                tally.note(show) { $0.links.append((seed, seed.weight / (1 + Double(index) * PicksConstants.placeDrop))) }
            }
        }
        for (request, shows) in found {
            for show in shows {
                tally.note(show) { candidate in
                    if let kind = request.kind { candidate.kinds.insert(kind) }
                    if let service = request.service { candidate.services.insert(service) }
                }
            }
        }
        return Array(tally.candidates.values)
    }

    /// Notes a service's Top 10, keeping each show's best place, and what just arrived there.
    private func count(_ chart: ServiceChart, in tally: inout PickTally) {
        let service = sources.services.first { WatchLink.isSame($0.providerName, chart.name) }?.providerName ?? chart.name
        for (index, entry) in chart.top.enumerated() {
            guard let show = charted[entry.tmdbID] else { continue }
            tally.note(show) { candidate in
                candidate.charts += 1
                candidate.services.insert(service)
                if index + 1 < candidate.chart?.place ?? .max { candidate.chart = (index + 1, chart.name) }
            }
        }
        for entry in chart.arriving {
            guard let show = charted[entry.tmdbID] else { continue }
            tally.note(show) { candidate in
                candidate.services.insert(service)
                candidate.arriving = candidate.arriving ?? chart.name
            }
        }
    }
}

/// Candidates as they're gathered, one per show however many places it turns up in.
private nonisolated struct PickTally {
    private(set) var candidates: [Int: PickCandidate] = [:]

    mutating func note(_ show: TmdbShowSummary, _ change: (inout PickCandidate) -> Void) {
        var candidate = candidates[show.id] ?? PickCandidate(show: show)
        change(&candidate)
        candidates[show.id] = candidate
    }
}

/// One more question for TMDB: recent or popular shows of a genre or theme, or on a service.
nonisolated struct PickRequest: Hashable, Sendable {
    /// A TMDB genre, or one of `PickTheme`'s when below zero.
    var kind: Int?
    var service: String?
    /// The member's genres to look in when no one kind is asked for.
    var among: [Int] = []
    var recentOnly = true
}
