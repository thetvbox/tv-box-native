import Foundation

/// Tells a line that could name a show from what else is written on posters, web pages, and app screens.
nonisolated enum Relevance {
    static func couldBeTitle(_ text: String) -> Bool {
        let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard line.count <= ImportConstants.longestTitle, line.contains(where: \.isLetter),
              line.split(separator: " ").count <= ImportConstants.mostTitleWords,
              !ImportConstants.notTitles.contains(line.lowercased()) else { return false }
        return line.firstMatch(of: promotion) == nil && line.firstMatch(of: address) == nil
    }

    /// Whether a table's kind column says a row is something other than TV, such as a movie.
    static func isTV(kind: String) -> Bool {
        let kind = kind.lowercased()
        return !ImportConstants.notTV.contains { kind.contains($0) }
    }

    /// "Only on Netflix", "A Netflix Series", "Now Streaming", "Official Trailer", and the like; a Regex never changes once built.
    private nonisolated(unsafe) static let promotion = #/
        (?i) \b (?: only \s* on \s+ \w+
        | (?:a|an|the) \s+ (?:new\s+)? (?:\w+\s+){1,2} (?:original|originals|series) $
        | original \s+ (?:series|show) | (?:now|start) \s+ streaming | streaming \s+ (?:now|on|only) | coming \s+ soon
        | official \s+ (?:poster|trailer|site|teaser) | (?:all|new) \s+ (?:episodes?|seasons?) | (?:season|series) \s+ (?:premiere|finale)
        | tv \s+ series | premieres? | rotten \s+ tomatoes | watch \s+ (?:now|trailer|on) | sign \s+ in ) \b
        /#
    private nonisolated(unsafe) static let address = /(?i)https?:|www\.|\w\.(?:com|org|net|tv|io)\b|@\w|^\d{1,2}:\d{2}/
}
