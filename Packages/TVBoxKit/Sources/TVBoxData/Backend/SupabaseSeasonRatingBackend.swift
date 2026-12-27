import Foundation
import Supabase

/// Stores season ratings in `season_ratings`.
nonisolated final class SupabaseSeasonRatingBackend: SeasonRatingBackend {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.seasonRatings)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(DataSchema.Column.userID, value: userID)
                .order(DataSchema.Column.ratedAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>] {
        try await SupabaseRows.batched(showIDs) { [client] batch in
            try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { from, to in
                client.from(DataSchema.Table.seasonRatings)
                    .select(DataSchema.Select.withUsername, count: SupabaseRows.countOption(from: from))
                    .in(DataSchema.Column.showID, values: batch)
                    .order(DataSchema.Column.id)
                    .range(from: from, to: to)
            }
        }
    }

    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>] {
        try await SupabaseRows.batched(memberIDs, by: DataLimits.membersPerRequest) { [client] batch in
            try await SupabaseRows.paged(maxRows: DataLimits.groupActivityFetch) { from, to in
                client.from(DataSchema.Table.seasonRatings)
                    .select(DataSchema.Select.withUsername, count: SupabaseRows.countOption(from: from))
                    .in(DataSchema.Column.userID, values: batch)
                    .order(DataSchema.Column.ratedAt, ascending: false)
                    .order(DataSchema.Column.id)
                    .range(from: from, to: to)
            }
        }
    }

    func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        let payload = try SupabaseRows.payload(of: rating, nullable: DataSchema.seasonRatingNullableColumns)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.seasonRatings)
                .upsert(payload, onConflict: DataSchema.Conflict.userSeason)
                .select()
        )
    }

    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        try await client.from(DataSchema.Table.seasonRatings)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.userID, value: userID)
            .eq(DataSchema.Column.showID, value: showID)
            .eq(DataSchema.Column.seasonNumber, value: seasonNumber)
            .execute()
    }
}
