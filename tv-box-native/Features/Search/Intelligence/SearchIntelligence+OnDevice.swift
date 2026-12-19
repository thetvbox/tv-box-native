import Foundation
import FoundationModels
import TVBoxData
import TVBoxSearch

extension SearchIntelligence {
    /// Apple Intelligence's on-device model where it's ready; nothing on iOS 18 or devices without it.
    static var onDevice: SearchIntelligence {
        guard #available(iOS 26, *), SystemLanguageModel.default.availability == .available else { return SearchIntelligence() }
        return SearchIntelligence(interpreter: OnDeviceSearchInterpreter(), writer: OnDevicePickWriter())
    }
}

/// Turns plain words into TMDB's filters with guided generation; genres come only from TMDB's own list.
@available(iOS 26, *)
private struct OnDeviceSearchInterpreter: SearchInterpreter {
    func search(for words: String, genres: [TmdbGenre]) async -> AskedSearch? {
        let names = genres.map(\.name).joined(separator: ", ")
        let session = LanguageModelSession(instructions: Instructions("""
            You turn a request for TV shows into search filters. Use only these genres, spelled exactly: \(names). \
            Leave out anything the request doesn't ask for. Countries and languages are ISO codes, such as GB or ko.
            """))
        guard let read = try? await session.respond(to: words, generating: ReadFilters.self).content else { return nil }
        let picked = genres.filter { genre in read.genres.contains { $0.caseInsensitiveCompare(genre.name) == .orderedSame } }
        let query = ShowQuery(
            genreIDs: picked.map(\.id),
            originCountry: read.country.isEmpty ? nil : read.country.uppercased(),
            originalLanguage: read.language.isEmpty ? nil : read.language.lowercased(),
            firstYear: read.fromYear > 0 ? read.fromYear : nil,
            lastYear: read.toYear > 0 ? read.toYear : nil,
            longestEpisode: read.longestEpisodeMinutes > 0 ? read.longestEpisodeMinutes : nil,
            endedOnly: read.finishedOnly
        )
        let like = read.likeShow.isEmpty ? nil : read.likeShow
        guard query != ShowQuery() || like != nil else { return nil }
        return AskedSearch(query: query, like: like)
    }
}

/// The filters the model reads from a request; empty text and 0 stand for what the request doesn't say.
@available(iOS 26, *)
@Generable
private struct ReadFilters {
    @Guide(description: "Genres from the list that the request asks for")
    var genres: [String]
    @Guide(description: "ISO country code where the show is made, like GB for British, or empty")
    var country: String
    @Guide(description: "ISO language code the show is made in, like ko for Korean, or empty")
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
}

/// Writes one line on why a pick suits someone who loved another show, from TMDB's own description; nothing else.
@available(iOS 26, *)
private struct OnDevicePickWriter: PickReasonWriter {
    func reason(for pick: String, about overview: String, genres: [String], because favorite: String) async -> String? {
        let session = LanguageModelSession(instructions: Instructions("""
            Write one short, warm line (under 14 words) saying why someone who loved \(favorite) may enjoy \(pick). \
            Use only the description given. Don't name any other show or person.
            """))
        let prompt = "\(pick) (\(genres.joined(separator: ", "))): \(overview)"
        guard let line = try? await session.respond(to: prompt).content else { return nil }
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"")))
        return trimmed.isEmpty || trimmed.count > SearchIntelligenceLimits.longestReason ? nil : trimmed
    }
}

private enum SearchIntelligenceLimits {
    /// A reason longer than this has run past one line, so the plain one is shown instead.
    static let longestReason = 110
}
