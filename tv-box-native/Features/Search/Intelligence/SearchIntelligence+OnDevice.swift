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

/// Works out plain words with guided generation: what kind of show, the people named, or the one show described, all checked on TMDB after.
@available(iOS 26, *)
private struct OnDeviceSearchInterpreter: SearchInterpreter {
    private static let options = GenerationOptions(samplingMode: .greedy)

    func person(misspelledAs name: String) async -> String? {
        let session = LanguageModelSession(instructions: Instructions("""
            Someone typed a famous actor's name into a search with spelling mistakes. Answer with the famous actor they mean, \
            or nothing if it isn't a person's name.
            """))
        return try? await session.respond(to: name, generating: MeantPerson.self, options: Self.options).content.name
    }

    func guess(at words: String, genres: [TmdbGenre]) async -> SearchGuess {
        let isDescription = words.split(whereSeparator: \.isWhitespace).count > SearchIntelligence.longestWish
        let shows = isDescription ? await shows(describedBy: words) : []
        let names = genres.map(\.name).joined(separator: ", ")
        let session = LanguageModelSession(instructions: Instructions("""
            You read what someone typed into a TV app's search. Use only these genres, spelled exactly: \(names). \
            Only fill in what the search says; leave everything else empty.
            """))
        let read = try? await session.respond(to: words, generating: ReadSearch.self, options: Self.options).content
        return SearchGuess(terms: read?.terms(genres: genres) ?? [], people: read?.people ?? [], shows: shows)
    }

    /// Asked by itself, since the model remembers shows better with nothing else to fill in.
    private func shows(describedBy words: String) async -> [String] {
        let session = LanguageModelSession(instructions: Instructions("""
            You know every well-known TV series and what happens in it. Someone describes one they can't name. \
            Answer with the real TV series whose plot fits best.
            """))
        return (try? await session.respond(to: words, generating: RememberedShows.self, options: Self.options).content.titles) ?? []
    }
}

/// What the model reads from a search; empty when the search doesn't say.
@available(iOS 26, *)
@Generable
private struct ReadSearch {
    @Guide(description: "Full names of the actors or creators it names, with their spelling corrected",
           .maximumCount(SearchIntelligence.mostPeople))
    var people: [String]
    @Guide(description: "Genres from the list that fit what it asks for", .maximumCount(SearchIntelligence.mostThemes))
    var genres: [String]
    @Guide(description: "What it wants the shows to be about, in one or two of its own words each",
           .maximumCount(SearchIntelligence.mostThemes))
    var themes: [String]
    @Guide(description: "The TV show it wants something like, or empty")
    var likeShow: String

    func terms(genres known: [TmdbGenre]) -> [SearchTerm] {
        var terms: [SearchTerm] = likeShow.isEmpty ? [] : [.like(likeShow)]
        terms += known.filter { genre in genres.contains { $0.caseInsensitiveCompare(genre.name) == .orderedSame } }.map(SearchTerm.genre)
        terms += themes.filter { !$0.isEmpty }.map { .theme($0.lowercased()) }
        return terms
    }
}

/// Who a misspelled name stands for.
@available(iOS 26, *)
@Generable
private struct MeantPerson {
    @Guide(description: "The actor's full name, spelled correctly, or empty")
    var name: String
}

/// The shows a description could mean.
@available(iOS 26, *)
@Generable
private struct RememberedShows {
    @Guide(description: "Titles of real TV series, the best fit first", .maximumCount(SearchIntelligence.mostShows))
    var titles: [String]
}
