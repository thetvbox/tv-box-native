import Foundation
import Supabase

/// Stores where shows stream for the member, in `streaming_choices`; the database shows each member only their own.
public nonisolated final class SupabaseStreamingOverrideBackend: StreamingOverrideBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(showID: Int) async throws -> StreamingOverride? {
        try await SupabaseRows.firstRow(
            client.from(DataSchema.Table.streamingChoices).select().eq(DataSchema.Column.showID, value: showID)
        )
    }

    public func fetchChoices() async throws -> [Int: StreamingOverride] {
        let rows: [StreamingOverride] = try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { [client] from, to in
            client.from(DataSchema.Table.streamingChoices)
                .select(count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.showID)
                .range(from: from, to: to)
        }
        return Dictionary(rows.map { ($0.showID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func set(showID: Int, provider: ProviderChoice, memberID: UUID) async throws -> StreamingOverride {
        let values = OverrideValues(showID: showID, provider: provider, memberID: memberID, updatedAt: .now)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.streamingChoices)
                .upsert(values, onConflict: DataSchema.Conflict.userShow)
                .select()
        )
    }

    public func clear(showID: Int) async throws {
        try await client.from(DataSchema.Table.streamingChoices)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.showID, value: showID)
            .execute()
    }
}

private nonisolated struct OverrideValues: Encodable {
    let showID: Int
    let providerID: Int?
    let providerName: String
    let providerLogoPath: String?
    let memberID: UUID
    let updatedAt: Date

    init(showID: Int, provider: ProviderChoice, memberID: UUID, updatedAt: Date) {
        self.showID = showID
        providerID = provider.id
        providerName = provider.name
        providerLogoPath = provider.logoPath
        self.memberID = memberID
        self.updatedAt = updatedAt
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(showID, forKey: .showID)
        try container.encode(providerID, forKey: .providerID)
        try container.encode(providerName, forKey: .providerName)
        try container.encode(providerLogoPath, forKey: .providerLogoPath)
        try container.encode(memberID, forKey: .memberID)
        try container.encode(updatedAt, forKey: .updatedAt)
    }

    enum CodingKeys: String, CodingKey {
        case showID = "show_id"
        case providerID = "provider_id"
        case providerName = "provider_name"
        case providerLogoPath = "provider_logo_path"
        case memberID = "user_id"
        case updatedAt = "updated_at"
    }
}
