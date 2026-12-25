import Foundation
import TVBoxData
import TVBoxSearch

extension SearchIntelligence {
    /// UI tests turn the help on with `-uitest-intelligence`, answered the same way every time, so its screens can be checked.
    static var offline: (any SearchInterpreter)? {
        ProcessInfo.processInfo.arguments.contains(OfflineConstants.intelligenceArgument) ? OfflineSearchInterpreter() : nil
    }
}

/// Reads every request as dramas, after a moment as the model takes, except the few whose words ask for something else.
private struct OfflineSearchInterpreter: SearchInterpreter {
    func person(misspelledAs name: String) async -> String? { nil }

    func guess(at words: String, genres: [TmdbGenre]) async -> SearchGuess {
        try? await Task.sleep(for: OfflineConstants.askDelay)
        if words.localizedStandardContains(OfflineConstants.everyGenreWord) { return SearchGuess(terms: genres.map(SearchTerm.genre)) }
        if words.localizedStandardContains(OfflineConstants.describedWord) { return SearchGuess(shows: OfflineConstants.describedShows) }
        guard !words.localizedStandardContains(OfflineConstants.unclearWord) else { return SearchGuess() }
        return SearchGuess(terms: genres.filter { $0.name == OfflineConstants.askedGenre }.map(SearchTerm.genre))
    }
}
