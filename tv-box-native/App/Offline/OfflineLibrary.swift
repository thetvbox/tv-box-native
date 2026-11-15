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
        timestamp(now.addingTimeInterval(-TimeInterval(daysAgo) * OfflineConstants.Watching.secondsPerDay))
    }

    /// The columns every per-show row shares, merged with the row's own.
    static func showRow(_ userID: UUID, show: Int, name: String, extra: [String: Any]) -> [String: Any] {
        let base: [String: Any] = [
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": show, "show_name": name, "show_poster_path": NSNull()
        ]
        return base.merging(extra) { _, new in new }
    }
}

/// Watched episodes kept in memory for UI tests.
nonisolated final class OfflineWatchedBackend: WatchedBackend {
    private let rows: Mutex<[EpisodeWatched]>
    private let faults: OfflineFaults

    init(rows: [EpisodeWatched] = [], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.rows = Mutex(rows)
    }

    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] {
        try faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && $0.showID == showID } }
    }

    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] {
        try faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && (!datedOnly || !$0.watchedAtUnknown) } }
    }

    func upsert(_ upserts: [EpisodeWatched]) async throws -> [EpisodeWatched] {
        try faults.failIfAsked()
        rows.withLock { stored in
            for row in upserts {
                stored.removeAll { $0.userID == row.userID && $0.showID == row.showID && $0.key == row.key }
                stored.append(row)
            }
        }
        return upserts
    }

    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        try faults.failIfAsked()
        let keys = Set(episodes)
        rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID && keys.contains($0.key) } }
    }

    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] {
        try faults.failIfAsked()
        return summaries(rows.withLock { $0.filter { $0.userID == userID } })
    }

    func fetchShowSummariesAllUsers(limit: Int) async throws -> [ShowWatchSummary] {
        try faults.failIfAsked()
        return summaries(rows.withLock { $0 })
    }

    /// One rollup per member and show, newest first, the way the database view makes them.
    private func summaries(_ rows: [EpisodeWatched]) -> [ShowWatchSummary] {
        Dictionary(grouping: rows) { [$0.userID.uuidString, String($0.showID)] }.values
            .compactMap { ShowWatchSummary(episodes: $0) }
            .sorted { $0.lastWatchedAt > $1.lastWatchedAt }
    }

    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        try faults.failIfAsked(userID.uuidString)
        return []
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
        try faults.failIfAsked("\(Row.self)\(userID)")
        return rows.withLock { $0.filter { $0.userID == userID } }
    }

    func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        try faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.first { $0.userID == userID && $0.showID == showID } }
    }

    func fetchForShow(showID: Int) async throws -> [WithUser<Row>] {
        try faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.filter { $0.showID == showID }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func fetchAllUsers(limit: Int) async throws -> [WithUser<Row>] {
        try faults.failIfAsked("\(Row.self)")
        return rows.withLock { $0.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func upsert(_ row: Row) async throws -> Row {
        try faults.failIfAsked("\(Row.self)")
        rows.withLock { stored in
            stored.removeAll { $0.userID == row.userID && $0.showID == row.showID }
            stored.append(row)
        }
        return row
    }

    func delete(userID: UUID, showID: Int) async throws {
        try faults.failIfAsked()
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
        try faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID && $0.showID == showID } }
    }

    func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] {
        try faults.failIfAsked()
        return rows.withLock { $0.filter { $0.userID == userID } }
    }

    func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch {
        try faults.failIfAsked()
        rows.withLock { $0.append(rewatch) }
        return rewatch
    }

    func delete(id: UUID) async throws {
        try faults.failIfAsked()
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

    func fetchForShow(showID: Int) async throws -> [WithUser<SeasonRating>] {
        try faults.failIfAsked()
        return rows.withLock { $0.filter { $0.showID == showID }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>] {
        try faults.failIfAsked()
        return rows.withLock { $0.sorted { $0.ratedAt > $1.ratedAt }.map { WithUser(row: $0, username: usernames[$0.userID]) } }
    }

    func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        try faults.failIfAsked()
        rows.withLock { stored in
            stored.removeAll { $0.userID == rating.userID && $0.showID == rating.showID && $0.seasonNumber == rating.seasonNumber }
            stored.append(rating)
        }
        return rating
    }

    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        try faults.failIfAsked()
        return rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID && $0.seasonNumber == seasonNumber } }
    }
}
