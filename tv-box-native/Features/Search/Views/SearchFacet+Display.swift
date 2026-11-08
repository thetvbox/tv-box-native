import TVBoxSearch

extension SearchFacet {
    /// The symbol on the facet's token and in its suggestion.
    var symbol: String {
        switch self {
        case .platform: SearchViewConstants.Symbol.platform
        case .genre: SearchViewConstants.Symbol.genre
        }
    }
}
