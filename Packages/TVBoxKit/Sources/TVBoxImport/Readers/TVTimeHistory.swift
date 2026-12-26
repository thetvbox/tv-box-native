import Foundation
import TVBoxData

/// Reads the episodes TV Time's GDPR export lists as watched, from its `tracking-prod-records-v2.csv`.
nonisolated enum TVTimeHistory {
    private typealias Column = ImportConstants.TVTimeColumn

    /// Whether a CSV's header is TV Time's tracking table.
    static func matches(_ table: CSVTable) -> Bool {
        Column.required.allSatisfy(table.header.contains)
    }

    static func episodes(in table: CSVTable) -> [ImportedEpisode] {
        table.rows.compactMap(episode)
    }

    /// A first watch of a regular episode; rewatches, specials, and rows without a show are left out.
    private static func episode(_ row: [String: String]) -> ImportedEpisode? {
        guard let key = row[Column.key], key.hasPrefix(ImportConstants.tvTimeWatchPrefix),
              row[Column.special] != ImportConstants.tvTimeTrue,
              let title = row[Column.showName].flatMap(nonEmpty),
              let season = number(row, Column.season, Column.seasonFallback),
              let episode = number(row, Column.episode, Column.episodeFallback) else { return nil }
        let filledIn = row[Column.bulkType] == ImportConstants.tvTimeFilledIn
        return ImportedEpisode(
            show: ImportedShowID(tmdb: nil, tvdb: row[Column.showID].flatMap { Int($0) }, title: title),
            season: season,
            episode: episode,
            watchedAt: filledIn ? nil : date(row[Column.updatedAt]) ?? date(row[Column.createdAt]),
            runtimeMinutes: row[Column.runtime].flatMap { Int($0) }.map { $0 / DataLimits.secondsPerMinute }
        )
    }

    /// The column's number, or the fallback column's when TV Time left the first empty.
    private static func number(_ row: [String: String], _ column: String, _ fallback: String) -> Int? {
        row[column].flatMap { Int($0) } ?? row[fallback].flatMap { Int($0) }
    }

    /// TV Time's "2026-07-11 10:41:08" in UTC, or its microseconds since 1970.
    private static func date(_ text: String?) -> Date? {
        guard let text = text.flatMap(nonEmpty) else { return nil }
        if let microseconds = Double(text) { return Date(timeIntervalSince1970: microseconds / ImportConstants.microsecondsPerSecond) }
        return try? Date(text.replacing(" ", with: "T") + ImportConstants.utcSuffix, strategy: .iso8601)
    }

    private static func nonEmpty(_ text: String) -> String? {
        text.isEmpty ? nil : text
    }
}
