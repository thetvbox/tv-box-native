import Foundation

/// TVmaze's dates for a show, which come before TMDB's: TMDB often has a streaming show a day early, or a channel's later date.
public nonisolated struct EpisodeSchedule: Equatable, Sendable {
    /// When TVmaze says one episode airs.
    struct Entry: Equatable, Sendable {
        /// The day where it airs, such as "2026-12-30".
        let day: String
        /// The exact moment, known only for channels that keep to a time.
        var moment: Date?
        var title: String?
    }

    private let entries: [EpisodeKey: Entry]
    /// Each season's episodes by their names, leaving out names that say nothing or that the season uses twice.
    private let byTitle: [Int: [String: Entry]]

    init(entries: [EpisodeKey: Entry] = [:]) {
        self.entries = entries
        byTitle = Dictionary(grouping: entries, by: \.key.season).mapValues { season in
            let named = season.compactMap { row in EpisodeTitle.meaningful(row.value.title).map { ($0, row.value) } }
            return Dictionary(grouping: named, by: \.0).compactMapValues { $0.count == 1 ? $0.first?.1 : nil }
        }
    }

    /// A schedule of plain days, for a channel's times and names nobody needs.
    public init(days: [EpisodeKey: String]) {
        self.init(entries: days.mapValues { Entry(day: $0) })
    }

    /// The day each of a season's episodes airs where the member is, for those TMDB has a date for and TVmaze can say better.
    public func days(for episodes: [TmdbEpisode], calendar: Calendar = .current) -> [EpisodeKey: String] {
        guard !entries.isEmpty else { return [:] }
        var days: [EpisodeKey: String] = [:]
        var moves = Set<Int>()
        for episode in episodes {
            guard let listed = episode.airDate, let entry = entry(for: episode, listed: listed) else { continue }
            days[episode.key] = entry.moment.map { AirDates.text($0, calendar: calendar) } ?? entry.day
            // By the day where it airs, since a channel's time says nothing of an episode it hasn't given one.
            if let move = AirDates.days(from: listed, to: entry.day) { moves.insert(move) }
        }
        // When TMDB is off by the same day or so all season, it's off for the episodes TVmaze hasn't listed yet too.
        guard moves.count == 1, let move = moves.first, move != 0, abs(move) <= DataLimits.sameReleaseDays else { return days }
        for episode in episodes where days[episode.key] == nil {
            days[episode.key] = episode.airDate.flatMap { AirDates.moved($0, by: move) }
        }
        return days
    }

    /// The same episode in TVmaze: by its name, else by its number when nothing suggests the two sites number them differently.
    private func entry(for episode: TmdbEpisode, listed: String) -> Entry? {
        let title = EpisodeTitle.meaningful(episode.name)
        if let title, let named = byTitle[episode.seasonNumber]?[title] { return named }
        guard let numbered = entries[episode.key], let apart = AirDates.days(from: listed, to: numbered.day) else { return nil }
        let other = EpisodeTitle.meaningful(numbered.title)
        let namesDiffer = title.flatMap { title in other.map { !EpisodeTitle.overlap(title, $0) } } ?? false
        let limit = namesDiffer ? DataLimits.sameReleaseDays : DataLimits.sameEpisodeDays
        return abs(apart) <= limit ? numbered : nil
    }
}

/// Episode names compared across sites, whatever their punctuation and accents.
private nonisolated enum EpisodeTitle {
    /// A name's letters and digits, or nil for one that says nothing, such as "Episode 5" or "TBA".
    static func meaningful(_ title: String?) -> String? {
        guard let title else { return nil }
        let folded = title.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        guard !folded.contains(/^\W*(episode|tba|tbd|part|chapter)?\W*[0-9]*\W*$/) else { return nil }
        return folded.filter { $0.isLetter || $0.isNumber }
    }

    /// Whether one name holds the other, as "Salem Coven: Witch City" holds "Witch City".
    static func overlap(_ one: String, _ other: String) -> Bool {
        one.contains(other) || other.contains(one)
    }
}
