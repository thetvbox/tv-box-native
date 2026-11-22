import Foundation
import Supabase

/// Stores watched episodes in `episode_watched` and reads its per-show summary views.
nonisolated final class SupabaseWatchedBackend: WatchedBackend {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.episodeWatched)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.userID, value: userID)
                .eq(DataSchema.Column.showID, value: showID)
                .order(DataSchema.Column.watchedAt, ascending: false)
                .order(DataSchema.Column.seasonNumber, ascending: false)
                .order(DataSchema.Column.episodeNumber, ascending: false)
                .range(from: from, to: to)
        }
    }

    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            var query = client.from(DataSchema.Table.episodeWatched)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.userID, value: userID)
            if datedOnly { query = query.eq(DataSchema.Column.watchedAtUnknown, value: false) }
            return query
                .order(DataSchema.Column.watchedAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    /// Every member's watch of one episode with their usernames, most recent first.
    func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.episodeWatched)
                .select(DataSchema.Select.withUsername)
                .eq(DataSchema.Column.showID, value: showID)
                .eq(DataSchema.Column.seasonNumber, value: episode.season)
                .eq(DataSchema.Column.episodeNumber, value: episode.episode)
                .order(DataSchema.Column.watchedAt, ascending: false)
        )
    }

    func upsert(_ rows: [EpisodeWatched]) async throws -> [EpisodeWatched] {
        guard !rows.isEmpty else { return [] }
        let payloads = try rows.map { try SupabaseRows.payload(of: $0, nullable: DataSchema.episodeNullableColumns) }
        return try await SupabaseRows.rows(
            client.from(DataSchema.Table.episodeWatched)
                .upsert(payloads, onConflict: DataSchema.Conflict.userEpisode)
                .select()
        )
    }

    /// Deletes the episodes in batches, so a long list never makes a URL the server rejects.
    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        for start in stride(from: 0, to: episodes.count, by: DataLimits.episodesPerDeleteRequest) {
            let batch = episodes[start ..< min(start + DataLimits.episodesPerDeleteRequest, episodes.count)]
            let match = batch
                .map { "and(\(DataSchema.Column.seasonNumber).eq.\($0.season),\(DataSchema.Column.episodeNumber).eq.\($0.episode))" }
                .joined(separator: ",")
            try await client.from(DataSchema.Table.episodeWatched)
                .delete(returning: .minimal)
                .eq(DataSchema.Column.userID, value: userID)
                .eq(DataSchema.Column.showID, value: showID)
                .or(match)
                .execute()
        }
    }

    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.watchSummary).select().eq(DataSchema.Column.userID, value: userID)
        )
    }

    /// Every member's per-show totals, one row per member and show, for the group feeds.
    func fetchShowSummariesAllUsers(limit: Int) async throws -> [ShowWatchSummary] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.watchSummary)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.userID)
                .order(DataSchema.Column.showID)
                .range(from: from, to: to)
        }
    }

    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.undatedSummary).select().eq(DataSchema.Column.userID, value: userID)
        )
    }
}
