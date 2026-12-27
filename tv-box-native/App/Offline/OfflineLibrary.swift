import Foundation
import TVBoxCore
import Synchronization
import TVBoxData

/// Builds a stored row the way the database would send it back, for UI tests.
nonisolated enum OfflineRows {
    static func decode<Row: Decodable>(_ type: Row.Type, _ fields: [String: Any]) -> Row? {
        guard let data = try? JSONSerialization.data(withJSONObject: fields) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(type, from: data)
    }

    static func timestamp(_ date: Date) -> String {
        date.ISO8601Format()
    }

    /// The time some hours before now, as the database writes it.
    static func timestamp(hoursAgo: Double, now: Date) -> String {
        timestamp(now.addingTimeInterval(-hoursAgo * OfflineConstants.secondsPerHour))
    }

    /// The time some days before now, as the database writes it.
    static func timestamp(daysAgo: Int, now: Date) -> String {
        timestamp(now.addingTimeInterval(-TimeInterval(daysAgo) * DataLimits.secondsPerDay))
    }

    /// A seeded row's poster: none in UI tests, and one the App Store screenshots swap for the show's real poster.
    static func tourPoster(_ show: Int) -> String? {
        OfflineConstants.usesLiveCatalog ? "/\(OfflineConstants.tourPosterPrefix)\(show)" : nil
    }

    /// The columns every per-show row shares, merged with the row's own.
    static func showRow(_ userID: UUID, show: Int, name: String, extra: [String: Any]) -> [String: Any] {
        let base: [String: Any] = [
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": show, "show_name": SampleNames.show(name),
            "show_poster_path": tourPoster(show) as Any? ?? NSNull()
        ]
        return base.merging(extra) { _, new in new }
    }
}

/// Watched episodes kept in memory for UI tests.
nonisolated final class OfflineWatchedBackend: WatchedBackend {
    private let rows: Mutex<[EpisodeWatched]>
    private let usernames: [UUID: String]
    private let faults: OfflineFaults

    init(rows: [EpisodeWatched] = [], usernames: [UUID: String] = [:], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.usernames = usernames
        self.rows = Mutex(rows)
    }

    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && $0.showID == showID } }
    }

    func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched] {
        try await faults.failIfAsked()
        let wanted = Set(showIDs)
        return rows.withLock { $0.filter { $0.userID == userID && wanted.contains($0.showID) } }
    }

    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && (!datedOnly || !$0.watchedAtUnknown) } }
    }

    func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>] {
        try await faults.failIfAsked()
        return rows.withLock { stored in
            stored.filter { $0.showID == showID && $0.key == episode }.map { WithUser(row: $0, username: usernames[$0.userID]) }
        }
    }

    func upsert(_ upserts: [EpisodeWatched]) async throws -> [EpisodeWatched] {
        try await faults.failIfAsked()
        rows.withLock { stored in
            for row in upserts {
                stored.removeAll { $0.userID == row.userID && $0.showID == row.showID && $0.key == row.key }
                stored.append(row)
            }
        }
        return upserts
    }

    func importEpisodes(_ imports: [EpisodeWatched]) async throws -> Int {
        try await faults.failIfAsked()
        return rows.withLock { stored in
            let new = imports.filter { row in !stored.contains { $0.userID == row.userID && $0.showID == row.showID && $0.key == row.key } }
            stored += new
            return new.count
        }
    }

    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        try await faults.failIfAsked()
        let keys = Set(episodes)
        rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID && keys.contains($0.key) } }
    }

    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] {
        try await faults.failIfAsked()
        return summaries(rows.withLock { $0.filter { $0.userID == userID } })
    }

    func fetchShowSummaries(ofMembers memberIDs: [UUID]) async throws -> [ShowWatchSummary] {
        try await faults.failIfAsked()
        return summaries(rows.withLock { $0.filter { memberIDs.contains($0.userID) } })
    }

    /// One rollup per member and show, newest first, the way the database view makes them.
    private func summaries(_ rows: [EpisodeWatched]) -> [ShowWatchSummary] {
        Dictionary(grouping: rows) { [$0.userID.uuidString, String($0.showID)] }.values
            .compactMap { ShowWatchSummary(episodes: $0) }
            .sorted { $0.lastWatchedAt > $1.lastWatchedAt }
    }

    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        try await faults.failIfAsked(userID.uuidString)
        let undated = rows.withLock { $0.filter { $0.userID == userID && $0.watchedAtUnknown } }
        return Dictionary(grouping: undated, by: \.showID).values.compactMap(Self.undatedSummary)
    }

    /// One show's undated episodes rolled up the way the database view does; a group always holds at least one episode.
    private static func undatedSummary(_ episodes: [EpisodeWatched]) -> UndatedShowWatchSummary? {
        let first = episodes[0]
        let sole = episodes.count == 1 ? first : nil
        return OfflineRows.decode(UndatedShowWatchSummary.self, [
            "user_id": first.userID.uuidString, "show_id": first.showID, "show_name": first.showName,
            "show_poster_path": first.showPosterPath as Any? ?? NSNull(), "episode_count": episodes.count,
            "seasons": Set(episodes.map(\.seasonNumber)).sorted(),
            "sole_season_number": sole?.seasonNumber as Any? ?? NSNull(), "sole_episode_number": sole?.episodeNumber as Any? ?? NSNull(),
            "added_at": OfflineRows.timestamp(episodes.map(\.createdAt).max() ?? first.createdAt)
        ])
    }
}

/// One kind of per-show row kept in memory for UI tests.
nonisolated final class OfflineShowRowBackend<Row: TrackedShowRow>: ShowRowBackend {
    private let rows: Mutex<[Row]>
    private let usernames: [UUID: String]
    private let faults: OfflineFaults

    init(rows: [Row] = [], usernames: [UUID: String] = [:], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.rows = Mutex(rows)
        self.usernames = usernames
    }

    func fetch(userID: UUID, limit: Int) async throws -> [Row] {
        try await faults.failIfAsked("\(Row.self)\(userID)")
        return rows.withLock { $0.filter { $0.userID == userID } }
    }

    func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        try await faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.first { $0.userID == userID && $0.showID == showID } }
    }

    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>] {
        try await faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.filter { showIDs.contains($0.showID) }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<Row>] {
        try await faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.filter { memberIDs.contains($0.userID) }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func upsert(_ row: Row) async throws -> Row {
        try await faults.failIfAsked("\(Row.self)")
        rows.withLock { stored in
            stored.removeAll { $0.userID == row.userID && $0.showID == row.showID }
            stored.append(row)
        }
        return row
    }

    func delete(userID: UUID, showID: Int) async throws {
        try await faults.failIfAsked()
        return rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID } }
    }
}

/// Rewatches kept in memory for UI tests.
nonisolated final class OfflineRewatchBackend: RewatchBackend {
    private let rows: Mutex<[ShowRewatch]>
    private let faults: OfflineFaults

    init(rows: [ShowRewatch] = [], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.rows = Mutex(rows)
    }

    func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && $0.showID == showID } }
    }

    func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID } }
    }

    func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch {
        try await faults.failIfAsked()
        rows.withLock { $0.append(rewatch) }
        return rewatch
    }

    func delete(id: UUID) async throws {
        try await faults.failIfAsked()
        return rows.withLock { $0.removeAll { $0.id == id } }
    }
}

/// Season ratings kept in memory for UI tests.
nonisolated final class OfflineSeasonRatingBackend: SeasonRatingBackend {
    private let rows: Mutex<[SeasonRating]>
    private let usernames: [UUID: String]
    private let faults: OfflineFaults

    init(rows: [SeasonRating] = [], usernames: [UUID: String] = [:], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.rows = Mutex(rows)
        self.usernames = usernames
    }

    func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID }.sorted { $0.ratedAt > $1.ratedAt } }
    }

    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { showIDs.contains($0.showID) }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>] {
        try await faults.failIfAsked("Seasons")
        return rows.withLock { stored in
            stored.filter { memberIDs.contains($0.userID) }.sorted { $0.ratedAt > $1.ratedAt }
                .map { WithUser(row: $0, username: usernames[$0.userID]) }
        }
    }

    func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        try await faults.failIfAsked()
        rows.withLock { stored in
            stored.removeAll { $0.userID == rating.userID && $0.showID == rating.showID && $0.seasonNumber == rating.seasonNumber }
            stored.append(rating)
        }
        return rating
    }

    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        try await faults.failIfAsked()
        return rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID && $0.seasonNumber == seasonNumber } }
    }
}
