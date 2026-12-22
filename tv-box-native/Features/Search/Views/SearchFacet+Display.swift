import TVBoxData
import TVBoxSearch

extension SearchFacet {
    /// The facet's name as shown, with services under their current names ("Apple TV", not "Apple TV+").
    var title: String {
        switch self {
        case .platform: ServiceName.short(name)
        case .genre: name
        }
    }

    /// The symbol on the facet's token and in its suggestion.
    var symbol: String {
        switch self {
        case .platform: SearchViewConstants.Symbol.platform
        case .genre(let genre): GenreSymbol.name(for: genre)
        }
    }
}
