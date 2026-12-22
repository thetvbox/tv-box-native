import Foundation
import TVBoxData

/// Whether finished shows must be rated.
public nonisolated enum RatedFilter: Hashable, Sendable, CaseIterable {
    case any, rated, unrated
}

/// The filters on a member's finished shows; within a kind any pick matches, and every kind picked must match.
public nonisolated struct HistoryFilter: Equatable, Sendable {
    public var rated = RatedFilter.any
    public var minimumRating: Double?
    public var genres: Set<String> = []
    public var decades: Set<Int> = []
    public var countries: Set<String> = []
    public var languages: Set<String> = []
    public var platforms: Set<String> = []
    public var statuses: Set<String> = []

    public init() {}

    /// How many kinds of filter are on.
    public var activeCount: Int {
        let picked = [genres.isEmpty, decades.isEmpty, countries.isEmpty, languages.isEmpty, platforms.isEmpty, statuses.isEmpty]
        return picked.count { !$0 } + (rated == .any ? 0 : 1) + (minimumRating == nil ? 0 : 1)
    }

    /// True when any filter is on, so the show details the filters read are needed.
    public var isActive: Bool {
        activeCount > 0
    }

    /// True when a filter needs TMDB's details of the shows, not just the member's own rows.
    var needsDetails: Bool {
        !(genres.isEmpty && decades.isEmpty && countries.isEmpty && languages.isEmpty && statuses.isEmpty)
    }
}

/// Every value the filters can offer, drawn from the shows themselves so the choices never lead nowhere.
public nonisolated struct HistoryFacets: Equatable, Sendable {
    public let genres: [TmdbGenre]
    public let decades: [Int]
    public let countries: [String]
    public let languages: [String]
    public let platforms: [String]
    public let statuses: [String]
}

/// Builds the history filters' choices and applies them.
nonisolated enum HistoryFiltering {
    static func facets(_ shows: [ShowActivity], details: [Int: TmdbShowDetail], platformNames: [Int: Set<String>]) -> HistoryFacets {
        let known = shows.compactMap { details[$0.showID] }
        return HistoryFacets(
            genres: Dictionary(known.flatMap { $0.genres.map { ($0.id, $0) } }) { first, _ in first }.values
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending },
            decades: Set(known.compactMap(decade)).sorted(by: >),
            countries: sorted(known.flatMap(\.originCountry)),
            languages: sorted(known.compactMap(\.originalLanguage)),
            platforms: ServiceName.ordered(shows.flatMap { platformNames[$0.showID] ?? [] }),
            statuses: sorted(known.compactMap(\.status))
        )
    }

    static func apply(
        _ filter: HistoryFilter,
        to shows: [ShowActivity],
        details: [Int: TmdbShowDetail],
        platformNames: [Int: Set<String>]
    ) -> [ShowActivity] {
        guard filter.isActive else { return shows }
        return shows.filter { show in
            matchesRating(show, filter) && matchesDetails(details[show.showID], filter)
                && matches(filter.platforms, platformNames[show.showID] ?? [])
        }
    }

    /// The decade a show first aired in, such as 2010 for 2014.
    static func decade(_ show: TmdbShowDetail) -> Int? {
        guard let year = show.firstAirDate.flatMap({ Int($0.prefix(ProfileConstants.yearLength)) }) else { return nil }
        return year - year % ProfileConstants.decadeLength
    }

    private static func matchesRating(_ show: ShowActivity, _ filter: HistoryFilter) -> Bool {
        switch filter.rated {
        case .rated where show.rating == nil, .unrated where show.rating != nil: return false
        default: break
        }
        guard let minimum = filter.minimumRating else { return true }
        return (show.rating ?? 0) >= minimum
    }

    private static func matchesDetails(_ detail: TmdbShowDetail?, _ filter: HistoryFilter) -> Bool {
        guard filter.needsDetails else { return true }
        guard let detail else { return false }
        return matches(filter.genres, Set(detail.genres.map(\.name)))
            && matches(filter.decades, Set([decade(detail)].compactMap { $0 }))
            && matches(filter.countries, Set(detail.originCountry))
            && matches(filter.languages, Set([detail.originalLanguage].compactMap { $0 }))
            && matches(filter.statuses, Set([detail.status].compactMap { $0 }))
    }

    private static func matches<Value: Hashable>(_ wanted: Set<Value>, _ values: Set<Value>) -> Bool {
        wanted.isEmpty || !wanted.isDisjoint(with: values)
    }

    private static func sorted(_ values: [String]) -> [String] {
        Set(values).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
