import Foundation
import TVBoxData
import TVBoxSearch

extension SearchIntelligence {
    /// UI tests turn the help on with `-uitest-intelligence`, answered the same way every time, so its screens can be checked.
    static var offline: (any SearchInterpreter)? {
        ProcessInfo.processInfo.arguments.contains(OfflineConstants.intelligenceArgument) ? OfflineSearchInterpreter() : nil
    }
}

/// Reads every request as dramas, after a moment as the model takes, except one it can't make out or one asking for every genre.
private struct OfflineSearchInterpreter: SearchInterpreter {
    func terms(for words: String, genres: [TmdbGenre]) async -> [SearchTerm] {
        try? await Task.sleep(for: OfflineConstants.askDelay)
        if words.localizedStandardContains(OfflineConstants.everyGenreWord) { return genres.map(SearchTerm.genre) }
        guard !words.localizedStandardContains(OfflineConstants.unclearWord) else { return [] }
        return genres.filter { $0.name == OfflineConstants.askedGenre }.map(SearchTerm.genre)
    }
}
