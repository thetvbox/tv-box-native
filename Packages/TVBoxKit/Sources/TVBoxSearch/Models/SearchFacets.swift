import Foundation
import TVBoxData

/// Filters shows by streaming service and genre, and counts what each filter would leave, the way multi-select facets do.
public nonisolated enum SearchFacets {
    /// The shows matching every kind of filter picked: any of the services, and any of the genres.
    public static func filter(
        _ shows: [TmdbShowSummary],
        by filters: [SearchFacet],
        platformNames: [Int: Set<String>]
    ) -> [TmdbShowSummary] {
        let picked = Picked(filters)
        return shows.filter { picked.matchesPlatform($0, platformNames) && picked.matchesGenre($0) }
    }

    /// Every service and genre among the shows, plus any already picked, alphabetically, each counted against the other kind's picks.
    public static func options(
        for shows: [TmdbShowSummary],
        filters: [SearchFacet],
        genres: [TmdbGenre],
        platformNames: [Int: Set<String>]
    ) -> FacetOptions {
        let picked = Picked(filters)
        var platformCounts = Dictionary(uniqueKeysWithValues: picked.platforms.map { ($0, 0) })
        var genreCounts = Dictionary(uniqueKeysWithValues: picked.genres.map { ($0, 0) })
        let known = Set(genres.map(\.id))
        for show in shows {
            let services = platformNames[show.id] ?? []
            let showGenres = (show.genreIDs ?? []).filter(known.contains)
            for name in services { platformCounts[name, default: 0] += picked.matchesGenre(show) ? 1 : 0 }
            for id in showGenres { genreCounts[id, default: 0] += picked.matchesPlatform(show, platformNames) ? 1 : 0 }
        }
        let pickedGenres = filters.compactMap { filter -> TmdbGenre? in
            if case .genre(let genre) = filter { genre } else { nil }
        }
        let byID = Dictionary((genres + pickedGenres).map { ($0.id, $0) }) { first, _ in first }
        return FacetOptions(
            platforms: platformCounts.map { FacetOption(facet: .platform($0.key), matches: $0.value) }.sorted(by: alphabetical),
            genres: genreCounts.compactMap { id, count in byID[id].map { FacetOption(facet: .genre($0), matches: count) } }
                .sorted(by: alphabetical)
        )
    }

    private static func alphabetical(_ lhs: FacetOption, _ rhs: FacetOption) -> Bool {
        lhs.facet.name.localizedStandardCompare(rhs.facet.name) == .orderedAscending
    }
}

/// The services and genres picked, split by kind.
private nonisolated struct Picked {
    let platforms: Set<String>
    let genres: Set<Int>

    init(_ filters: [SearchFacet]) {
        var platforms = Set<String>()
        var genres = Set<Int>()
        for filter in filters {
            switch filter {
            case .platform(let name): platforms.insert(name)
            case .genre(let genre): genres.insert(genre.id)
            }
        }
        self.platforms = platforms
        self.genres = genres
    }

    func matchesPlatform(_ show: TmdbShowSummary, _ names: [Int: Set<String>]) -> Bool {
        platforms.isEmpty || !platforms.isDisjoint(with: names[show.id] ?? [])
    }

    func matchesGenre(_ show: TmdbShowSummary) -> Bool {
        genres.isEmpty || !genres.isDisjoint(with: show.genreIDs ?? [])
    }
}
