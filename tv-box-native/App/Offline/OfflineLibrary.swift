import Foundation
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
}

/// Watched episodes kept in memory for UI tests.
nonisolated final class OfflineWatchedBackend: WatchedBackend {
    private let rows: Mutex<[EpisodeWatched]>

    init(rows: [EpisodeWatched] = []) {
        self.rows = Mutex(rows)
    }

    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] {
        rows.withLock { $0.filter { $0.showID == showID } }
    }

    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] {
        rows.withLock { $0.filter { !datedOnly || !$0.watchedAtUnknown } }
    }

    func upsert(_ upserts: [EpisodeWatched]) async throws -> [EpisodeWatched] {
        rows.withLock { stored in
            for row in upserts {
                stored.removeAll { $0.showID == row.showID && $0.key == row.key }
                stored.append(row)
            }
        }
        return upserts
    }

    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        let keys = Set(episodes)
        rows.withLock { $0.removeAll { $0.showID == showID && keys.contains($0.key) } }
    }

    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] {
        let stored = rows.withLock { $0 }
        return Dictionary(grouping: stored, by: \.showID).values.compactMap { ShowWatchSummary(episodes: $0) }
    }

    func fetchShowSummariesAllUsers(limit: Int) async throws -> [ShowWatchSummary] {
        []
    }

    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        []
    }
}

/// One kind of per-show row kept in memory for UI tests.
nonisolated final class OfflineShowRowBackend<Row: TrackedShowRow>: ShowRowBackend {
    private let rows: Mutex<[Row]>

    init(rows: [Row] = []) {
        self.rows = Mutex(rows)
    }

    func fetch(userID: UUID, limit: Int) async throws -> [Row] {
        rows.withLock { $0.filter { $0.userID == userID } }
    }

    func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        rows.withLock { $0.first { $0.userID == userID && $0.showID == showID } }
    }

    func fetchForShow(showID: Int) async throws -> [WithUser<Row>] {
        rows.withLock { $0.filter { $0.showID == showID }.map { WithUser(row: $0, username: OfflineConstants.groupUsername) } }
    }

    func fetchAllUsers(limit: Int) async throws -> [WithUser<Row>] {
        rows.withLock { $0.map { WithUser(row: $0, username: OfflineConstants.groupUsername) } }
    }

    func upsert(_ row: Row) async throws -> Row {
        rows.withLock { stored in
            stored.removeAll { $0.userID == row.userID && $0.showID == row.showID }
            stored.append(row)
        }
        return row
    }

    func delete(userID: UUID, showID: Int) async throws {
        rows.withLock { $0.removeAll { $0.userID == userID && $0.showID == showID } }
    }
}

/// Rewatches kept in memory for UI tests.
nonisolated final class OfflineRewatchBackend: RewatchBackend {
    private let rows = Mutex<[ShowRewatch]>([])

    func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] {
        rows.withLock { $0.filter { $0.showID == showID } }
    }

    func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] {
        rows.withLock { $0 }
    }

    func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch {
        rows.withLock { $0.append(rewatch) }
        return rewatch
    }

    func delete(id: UUID) async throws {
        rows.withLock { $0.removeAll { $0.id == id } }
    }
}

/// Season ratings kept in memory for UI tests.
nonisolated final class OfflineSeasonRatingBackend: SeasonRatingBackend {
    private let rows = Mutex<[SeasonRating]>([])

    func fetchForShow(showID: Int) async throws -> [WithUser<SeasonRating>] {
        rows.withLock { $0.filter { $0.showID == showID }.map { WithUser(row: $0, username: nil) } }
    }

    func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>] {
        rows.withLock { $0.map { WithUser(row: $0, username: nil) } }
    }

    func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        rows.withLock { stored in
            stored.removeAll { $0.showID == rating.showID && $0.seasonNumber == rating.seasonNumber }
            stored.append(rating)
        }
        return rating
    }

    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        rows.withLock { $0.removeAll { $0.showID == showID && $0.seasonNumber == seasonNumber } }
    }
}
