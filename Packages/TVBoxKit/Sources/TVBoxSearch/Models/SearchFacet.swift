import Foundation
import TVBoxData

/// One filter on Search: a streaming service or a genre.
public nonisolated enum SearchFacet: Hashable, Identifiable, Sendable {
    case platform(String)
    case genre(TmdbGenre)

    public var id: String {
        switch self {
        case .platform(let name): "platform-\(name)"
        case .genre(let genre): "genre-\(genre.id)"
        }
    }

    public var name: String {
        switch self {
        case .platform(let name): name
        case .genre(let genre): genre.name
        }
    }
}

/// A filter the member can pick, with how many of the shows on screen it would leave.
public nonisolated struct FacetOption: Identifiable, Equatable, Sendable {
    public let facet: SearchFacet
    public let matches: Int

    public var id: String { facet.id }
}

/// The filters that apply to the shows on screen, each with its live count.
public nonisolated struct FacetOptions: Equatable, Sendable {
    public let platforms: [FacetOption]
    public let genres: [FacetOption]

    public var isEmpty: Bool {
        platforms.isEmpty && genres.isEmpty
    }
}

/// One streaming service's popular shows, for a shelf on Search's front page.
public nonisolated struct ServiceShelf: Identifiable, Equatable, Sendable {
    public let name: String
    public let shows: [TmdbShowSummary]

    public var id: String { name }
}
