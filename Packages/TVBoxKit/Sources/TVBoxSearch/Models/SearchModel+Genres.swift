import TVBoxData

public extension SearchModel {
    /// Finds each genre the wide artwork of a show popular on the top services, none used twice; asked once the tiles are near.
    func loadGenreArtwork() async {
        guard facetsRead, !genres.isEmpty, genreArtwork.isEmpty else { return }
        let tmdb = services.tmdb
        let region = services.region
        let watchable = topServices.map(\.providerID)
        let popular = await boundedResults(for: genres.map(\.id)) { id in
            try? await tmdb.discoverShows(matching: .browse(providerIDs: watchable, genreIDs: [id], region: region))
        }
        guard !Task.isCancelled else { return }
        var used = Set<String>()
        var artwork: [Int: String] = [:]
        // The genres with the least to choose from pick first.
        for (genre, shows) in popular.sorted(by: { ($0.value.count, $0.key) < ($1.value.count, $1.key) }) {
            guard let path = shows.compactMap(\.backdropPath).first(where: { !used.contains($0) }) else { continue }
            used.insert(path)
            artwork[genre] = path
        }
        genreArtwork = artwork
    }
}
