import Foundation
import FoundationModels
import TVBoxData
import TVBoxSearch

extension SearchIntelligence {
    /// The on-device model where it's ready; nil on iOS 18 or devices without it, where Search goes by its own vocabulary.
    static var onDevice: (any SearchInterpreter)? {
        guard #available(iOS 26, *), SystemLanguageModel.default.availability == .available else { return nil }
        return OnDeviceSearchInterpreter()
    }
}

/// Turns plain words into search terms with guided generation; genres come only from TMDB's own list.
@available(iOS 26, *)
private struct OnDeviceSearchInterpreter: SearchInterpreter {
    func terms(for words: String, genres: [TmdbGenre]) async -> [SearchTerm] {
        let names = genres.map(\.name).joined(separator: ", ")
        let session = LanguageModelSession(instructions: Instructions("""
            You turn a request for TV shows into search filters. Use only these genres, spelled exactly: \(names). \
            Put moods, settings, and subjects that aren't genres in themes, as one or two plain words each, such as "horror", \
            "small town", or "revenge". Leave out anything the request doesn't ask for; most fields should stay empty.
            """))
        guard let read = try? await session.respond(to: words, generating: ReadFilters.self).content else { return [] }
        return read.terms(genres: genres)
    }
}

/// The filters the model reads from a request; empty text and 0 stand for what the request doesn't say.
@available(iOS 26, *)
@Generable
private struct ReadFilters {
    @Guide(description: "Genres from the list that the request asks for")
    var genres: [String]
    @Guide(description: "What it should be about, one or two words each, in English", .maximumCount(SearchIntelligence.mostThemes))
    var themes: [String]
    @Guide(description: "ISO country code where the show is made, only if the request names a country, like GB for British, or empty")
    var country: String
    @Guide(description: "ISO language code, only if the request names a language, like ko for Korean, or empty")
    var language: String
    @Guide(description: "Earliest year the show began, or 0")
    var fromYear: Int
    @Guide(description: "Latest year the show began, or 0")
    var toYear: Int
    @Guide(description: "Longest episode length in minutes when the request wants short episodes, like 30, or 0")
    var longestEpisodeMinutes: Int
    @Guide(description: "True only when the request wants shows that have finished their run")
    var finishedOnly: Bool
    @Guide(description: "A TV show the request says it wants something like, exactly as written, or empty")
    var likeShow: String

    func terms(genres known: [TmdbGenre]) -> [SearchTerm] {
        var terms: [SearchTerm] = likeShow.isEmpty ? [] : [.like(likeShow)]
        terms += known.filter { genre in genres.contains { $0.caseInsensitiveCompare(genre.name) == .orderedSame } }.map(SearchTerm.genre)
        terms += themes.filter { !$0.isEmpty }.map { .theme($0.lowercased()) }
        if !country.isEmpty { terms.append(.country(country.uppercased())) }
        if !language.isEmpty { terms.append(.language(language.lowercased())) }
        if fromYear > 0 || toYear > 0 { terms.append(.years(from: fromYear > 0 ? fromYear : nil, to: toYear > 0 ? toYear : nil)) }
        if longestEpisodeMinutes > 0 { terms.append(.episodesUnder(longestEpisodeMinutes)) }
        if finishedOnly { terms.append(.ended) }
        return terms
    }
}
