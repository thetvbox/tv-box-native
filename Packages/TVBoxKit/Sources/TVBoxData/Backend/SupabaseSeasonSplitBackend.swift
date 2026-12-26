import Foundation
import Supabase

/// Reads `season_splits` and records new splits through `record_season_splits`, which renumbers everyone's watches.
public nonisolated final class SupabaseSeasonSplitBackend: SeasonSplitBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(showID: Int) async throws -> [SeasonSplit] {
        try await SupabaseRows.rows(
            client.from(DataSchema.Table.seasonSplits)
                .select(DataSchema.Select.seasonSplit)
                .eq(DataSchema.Column.showID, value: showID)
                .order(DataSchema.Column.tmdbSeason)
        )
    }

    public func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]] {
        let rows: [ShowSeasonSplit] = try await SupabaseRows.batched(showIDs) { [client] batch in
            try await SupabaseRows.rows(
                client.from(DataSchema.Table.seasonSplits)
                    .select(DataSchema.Select.showSeasonSplit)
                    .in(DataSchema.Column.showID, values: batch)
                    .order(DataSchema.Column.tmdbSeason)
            )
        }
        return Dictionary(grouping: rows, by: \.showID).mapValues { $0.map(\.split) }
    }

    public func record(showID: Int, splits: [SeasonSplit]) async throws {
        try await client.rpc(DataSchema.RPC.recordSeasonSplits, params: RecordSplitsParams(showID: showID, splits: splits)).execute()
    }
}

private nonisolated struct ShowSeasonSplit: Decodable, Sendable {
    let showID: Int
    let split: SeasonSplit

    enum CodingKeys: String, CodingKey {
        case showID = "show_id"
    }

    init(from decoder: any Decoder) throws {
        showID = try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .showID)
        split = try SeasonSplit(from: decoder)
    }
}

private nonisolated struct RecordSplitsParams: Encodable, Sendable {
    let showID: Int
    let splits: [SeasonSplit]

    enum CodingKeys: String, CodingKey {
        case showID = "p_show_id"
        case splits = "p_splits"
    }
}
