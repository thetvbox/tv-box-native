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

    func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched] {
        try await SupabaseRows.batched(showIDs) { [client] batch in
            try await SupabaseRows.paged(maxRows: limit) { from, to in
                client.from(DataSchema.Table.episodeWatched)
                    .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                    .eq(DataSchema.Column.userID, value: userID)
                    .in(DataSchema.Column.showID, values: batch)
                    .order(DataSchema.Column.watchedAt, ascending: false)
                    .order(DataSchema.Column.seasonNumber, ascending: false)
                    .order(DataSchema.Column.episodeNumber, ascending: false)
                    .order(DataSchema.Column.showID)
                    .range(from: from, to: to)
            }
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

    /// The watches of one episode the member may see, with whose they are, most recent first.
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

    /// Sends the history in batches, so a long import never makes a request the server rejects.
    func importEpisodes(_ rows: [EpisodeWatched]) async throws -> Int {
        var added = 0
        for batch in rows.chunked(by: DataLimits.episodesPerImportRequest) {
            let payloads = try batch.map { try SupabaseRows.payload(of: $0, nullable: DataSchema.episodeNullableColumns) }
            let params = ImportParams(rows: payloads)
            let count: Int = try await client.rpc(DataSchema.RPC.importWatchedEpisodes, params: params).execute().value
            added += count
        }
        return added
    }

    /// Deletes the episodes in batches, so a long list never makes a URL the server rejects.
    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        for batch in episodes.chunked(by: DataLimits.episodesPerDeleteRequest) {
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
        try await fetchTotals(from: DataSchema.Table.watchSummary, userID: userID)
    }

    func fetchShowSummaries(ofMembers memberIDs: [UUID]) async throws -> [ShowWatchSummary] {
        try await SupabaseRows.batched(memberIDs, by: DataLimits.membersPerRequest) { [client] batch in
            try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { from, to in
                client.from(DataSchema.Table.watchSummary)
                    .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                    .in(DataSchema.Column.userID, values: batch)
                    .order(DataSchema.Column.userID)
                    .order(DataSchema.Column.showID)
                    .range(from: from, to: to)
            }
        }
    }

    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        try await fetchTotals(from: DataSchema.Table.undatedSummary, userID: userID)
    }

    /// One member's totals from a summary view, a row per show.
    private func fetchTotals<Row: Decodable & Sendable>(from view: String, userID: UUID) async throws -> [Row] {
        try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { [client] from, to in
            client.from(view)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.userID, value: userID)
                .order(DataSchema.Column.showID)
                .range(from: from, to: to)
        }
    }
}

/// The history an import sends, under the name the database function takes.
private nonisolated struct ImportParams: Encodable, Sendable {
    let rows: [[String: AnyJSON]]

    enum CodingKeys: String, CodingKey {
        case rows = "p_rows"
    }
}
