import Foundation
import TVBoxData
import TVBoxSearch

extension SearchIntelligence {
    /// UI tests turn the help on with `-uitest-intelligence`, answered the same way every time, so its screens can be checked.
    static var offline: SearchIntelligence {
        ProcessInfo.processInfo.arguments.contains(OfflineConstants.intelligenceArgument) ? standIn : SearchIntelligence()
    }

    /// The stand-ins themselves, for UI tests and previews.
    static let standIn = SearchIntelligence(interpreter: OfflineSearchInterpreter(), writer: OfflinePickWriter())
}

/// Reads every request as dramas, after a moment as the model takes, except one it can't make out or one asking for every genre.
private struct OfflineSearchInterpreter: SearchInterpreter {
    func search(for words: String, genres: [TmdbGenre]) async -> AskedSearch? {
        try? await Task.sleep(for: OfflineConstants.askDelay)
        if words.localizedStandardContains(OfflineConstants.everyGenreWord) {
            return AskedSearch(query: ShowQuery(genreIDs: genres.map(\.id)))
        }
        guard !words.localizedStandardContains(OfflineConstants.unclearWord),
              let drama = genres.first(where: { $0.name == OfflineConstants.askedGenre }) else { return nil }
        let ended = words.localizedStandardContains(OfflineConstants.finishedWord)
        return AskedSearch(query: ShowQuery(genreIDs: [drama.id], endedOnly: ended))
    }
}

/// Explains every pick by the favorite it came from.
private struct OfflinePickWriter: PickReasonWriter {
    func reason(for pick: String, about overview: String, genres: [String], because favorite: String) async -> String? {
        String(localized: "Picked because you loved \(favorite)")
    }
}
