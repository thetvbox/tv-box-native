import Foundation
import TVBoxData

/// A show picked for the member, with the facts behind it.
public nonisolated struct Pick: Identifiable, Equatable, Sendable {
    public let show: TmdbShowSummary
    public let heat: PickHeat?
    public let link: PickLink?
    /// The show's genres by name, the ones that suit the member most first.
    public let genres: [String]

    public var id: Int { show.id }
}

/// What makes a pick current.
public nonisolated enum PickHeat: Equatable, Sendable {
    /// Its place on a service's own Top 10.
    case chart(place: Int, service: String)
    case arriving(service: String)
    case trending
    /// It began within the last year.
    case new
}

/// What ties a pick to the member.
public nonisolated enum PickLink: Equatable, Sendable {
    /// TMDB recommends it to people who watched this show, which the member did.
    case watched(ShowRef)
    /// The member asked for more like this show.
    case asked(ShowRef)
    /// The member watches a lot of this genre.
    case genre(String)
    /// The member asked for more of this genre.
    case askedGenre(String)
}

/// What Search has already read that picks draw on.
public nonisolated struct PickSources: Equatable, Sendable {
    let trending: [TmdbShowSummary]
    let charts: [ServiceChart]
    let genres: [TmdbGenre]
    let services: [TmdbProviderListItem]
}

/// Kinds of show TMDB has no TV genre for, offered beside its genres when tuning; negative ids keep them apart from TMDB's.
nonisolated enum PickTheme {
    static let horror = -1
    static let thriller = -2
    static let romance = -3
    static let all = [
        TmdbGenre(id: horror, name: String(localized: "Horror", bundle: .module)),
        TmdbGenre(id: thriller, name: String(localized: "Thriller", bundle: .module)),
        TmdbGenre(id: romance, name: String(localized: "Romance", bundle: .module))
    ]
    /// The keyword behind each theme.
    static let keywords = [horror: "horror", thriller: "thriller", romance: "romance"]
}
