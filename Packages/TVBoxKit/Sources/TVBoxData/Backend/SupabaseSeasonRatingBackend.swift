import Foundation
import Supabase

/// Stores season ratings in `season_ratings`.
public nonisolated final class SupabaseSeasonRatingBackend: SeasonRatingBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchForShow(showID: Int) async throws -> [WithUser<SeasonRating>] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.seasonRatings).select(DataSchema.Select.withUsername).eq(DataSchema.Column.showID, value: showID)
        )
    }

    public func fetchRecentAllUsers(limit: Int) async throws -> [WithUser<SeasonRating>] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.seasonRatings)
                .select(DataSchema.Select.withUsername, count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.ratedAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    public func upsert(_ rating: SeasonRating) async throws -> SeasonRating {
        let payload = try SupabaseRows.payload(of: rating, nullable: DataSchema.seasonRatingNullableColumns)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.seasonRatings)
                .upsert(payload, onConflict: DataSchema.Conflict.userSeason)
                .select()
        )
    }

    public func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws {
        try await client.from(DataSchema.Table.seasonRatings)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.userID, value: userID)
            .eq(DataSchema.Column.showID, value: showID)
            .eq(DataSchema.Column.seasonNumber, value: seasonNumber)
            .execute()
    }
}
