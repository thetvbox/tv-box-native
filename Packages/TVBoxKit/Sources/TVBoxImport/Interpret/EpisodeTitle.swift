import Foundation

/// Reads the titles streaming services give in their viewing histories, such as Netflix's "You: Season 5: The Luckiest Guy in NY".
nonisolated enum EpisodeTitle {
    static func read(_ text: String) -> (show: String, span: WatchClaim.Span)? {
        let parts = text.components(separatedBy: separator)
        guard let at = parts.indices.dropFirst().dropLast().first(where: { isSeason(parts[$0], of: parts[0]) }) else { return nil }
        let show = parts[..<at].joined(separator: separator)
        let name = parts[(at + 1)...].joined(separator: separator)
        let season = parts[at].firstMatch(of: number).flatMap { Int($0.1) }
        if let episode = name.wholeMatch(of: numbered).flatMap({ Int($0.1) }) {
            return (show, .episodes(season: season ?? 1, first: episode, last: episode))
        }
        return (show, .titled(season: season, name: name))
    }

    /// "Season 5", "Part 2", "Limited Series", or the show's own name with a number, such as "Stranger Things 4".
    private static func isSeason(_ part: String, of show: String) -> Bool {
        part.wholeMatch(of: label) != nil || (part.hasPrefix(show) && part.firstMatch(of: number) != nil)
    }

    private static let separator = ": "
    /// A Regex never changes once built.
    private nonisolated(unsafe) static let label = #/
        (?i) (?:season|series|part|volume|vol\.|book|collection|temporada|staffel|saison|stagione) \s* \d{1,2}
        | limited \s series | miniseries
        /#
    private nonisolated(unsafe) static let number = /(\d{1,2})$/
    private nonisolated(unsafe) static let numbered = /(?i)episode\s*(\d{1,3})/
}
