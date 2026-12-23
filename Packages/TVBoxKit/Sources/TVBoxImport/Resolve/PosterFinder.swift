import Foundation
import TVBoxData

/// The show a picture is of, and the season when it's that season's own poster.
nonisolated struct PicturedShow: Equatable, Sendable {
    let match: MatchedShow
    let season: Int?
}

/// Recognizes a show from a picture of its poster: names it could be go to TMDB, and the picture is compared with their real posters.
nonisolated struct PosterFinder: Sendable {
    let matcher: ShowMatcher
    let vision: any DocumentVision

    /// The titles are Apple Intelligence's; without them the biggest words in the picture are tried.
    func find(in picture: Picture, named titles: [String]) async -> PicturedShow? {
        let phrases = titles.isEmpty ? Self.phrases(in: picture.text.words) : titles
        let shows = await candidates(for: Array(phrases.prefix(ImportConstants.Poster.searches)))
        if let seen = await recognized(in: picture.data, among: shows) { return seen }
        guard let name = phrases.first, !titles.isEmpty || Self.standsOut(picture.text.words) else { return nil }
        return await called(name, exactly: titles.isEmpty)
    }

    /// The shows TMDB finds for each phrase, the first phrase's first.
    private func candidates(for phrases: [String]) async -> [TmdbShowSummary] {
        let results = await boundedResults(for: phrases) { phrase in try? await matcher.tmdb.searchShows(query: phrase) }
        var shows: [TmdbShowSummary] = []
        for show in phrases.flatMap({ (results[$0] ?? []).prefix(ImportConstants.Poster.resultsPerSearch) })
        where !shows.contains(where: { $0.id == show.id }) {
            shows.append(show)
        }
        return Array(shows.prefix(ImportConstants.Poster.candidates))
    }

    /// The show whose poster, or one of its seasons' posters, looks the same as the picture.
    private func recognized(in data: Data, among shows: [TmdbShowSummary]) async -> PicturedShow? {
        guard !shows.isEmpty else { return nil }
        let distances = await vision.distances(from: data, to: shows.compactMap(\.posterPath))
        let own = { (show: TmdbShowSummary) in show.posterPath.flatMap { distances[$0] } ?? .infinity }
        for show in shows.sorted(by: { own($0) < own($1) }).prefix(ImportConstants.Poster.closeLooks) {
            guard let match = await matcher.matched(id: show.id) else { continue }
            let posters = match.seasons.filter { $0.seasonNumber > 0 && $0.posterPath != nil }
            let bySeason = await vision.distances(from: data, to: posters.compactMap(\.posterPath))
            let near = { (season: TmdbSeasonSummary) in season.posterPath.flatMap { bySeason[$0] } ?? .infinity }
            let season = posters.min { near($0) < near($1) }
            let nearest = season.map(near) ?? .infinity
            guard min(own(show), nearest) <= ImportConstants.Poster.samePoster else { continue }
            return PicturedShow(match: match, season: nearest <= own(show) ? season?.seasonNumber : nil)
        }
        return nil
    }

    /// The show by name alone, when no poster matched; a name TV Box read by itself has to be exact.
    private func called(_ name: String, exactly: Bool) async -> PicturedShow? {
        guard let match = await matcher.match(ImportedShowID(tmdb: nil, tvdb: nil, title: name)) else { return nil }
        if exactly, !match.isNamed(name) { return nil }
        return PicturedShow(match: match, season: nil)
    }

    /// What the title could be: the tallest words together, as a title on two lines, then each run of words, tallest first.
    static func phrases(in words: [PictureWords]) -> [String] {
        let titles = words.filter { Relevance.couldBeTitle($0.text) }
        guard let tallest = titles.map(\.height).max() else { return [] }
        let tall = titles.filter { $0.height >= tallest * ImportConstants.Poster.tallShare }
        let together = ImportConstants.Poster.titleLines.contains(tall.count) ? [tall.map(\.text).joined(separator: " ")] : []
        return (together + titles.sorted { $0.height > $1.height }.map(\.text)).reduce(into: []) { phrases, phrase in
            if !phrases.contains(phrase) { phrases.append(phrase) }
        }
    }

    /// Whether some words are far bigger than the rest, as a title is on a poster and a line in a list isn't.
    static func standsOut(_ words: [PictureWords]) -> Bool {
        let heights = words.map(\.height).sorted()
        guard let tallest = heights.last else { return false }
        return heights.count == 1 || tallest >= heights[heights.count / ImportConstants.Poster.middle] * ImportConstants.Poster.standout
    }
}
