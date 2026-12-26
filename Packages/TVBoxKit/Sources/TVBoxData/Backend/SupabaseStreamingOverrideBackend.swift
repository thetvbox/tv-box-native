import Foundation
import Supabase

/// Stores manual streaming corrections in `show_streaming_overrides`.
public nonisolated final class SupabaseStreamingOverrideBackend: StreamingOverrideBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetch(showID: Int) async throws -> StreamingOverride? {
        try await client.from(DataSchema.Table.streamingOverrides)
            .select()
            .eq(DataSchema.Column.showID, value: showID)
            .maybeSingle()
            .execute()
            .value
    }

    public func fetch(showIDs: [Int]) async throws -> [Int: StreamingOverride] {
        let rows: [StreamingOverride] = try await SupabaseRows.batched(showIDs) { [client] batch in
            try await SupabaseRows.rows(
                client.from(DataSchema.Table.streamingOverrides).select().in(DataSchema.Column.showID, values: batch)
            )
        }
        return Dictionary(rows.map { ($0.showID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func set(showID: Int, provider: ProviderChoice, updatedBy: UUID) async throws -> StreamingOverride {
        let values = OverrideValues(showID: showID, provider: provider, updatedBy: updatedBy, updatedAt: .now)
        return try await SupabaseRows.row(
            client.from(DataSchema.Table.streamingOverrides)
                .upsert(values, onConflict: DataSchema.Conflict.show)
                .select()
        )
    }

    public func clear(showID: Int) async throws {
        try await client.from(DataSchema.Table.streamingOverrides)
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
    let updatedBy: UUID
    let updatedAt: Date

    init(showID: Int, provider: ProviderChoice, updatedBy: UUID, updatedAt: Date) {
        self.showID = showID
        providerID = provider.id
        providerName = provider.name
        providerLogoPath = provider.logoPath
        self.updatedBy = updatedBy
        self.updatedAt = updatedAt
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(showID, forKey: .showID)
        try container.encode(providerID, forKey: .providerID)
        try container.encode(providerName, forKey: .providerName)
        try container.encode(providerLogoPath, forKey: .providerLogoPath)
        try container.encode(updatedBy, forKey: .updatedBy)
        try container.encode(updatedAt, forKey: .updatedAt)
    }

    enum CodingKeys: String, CodingKey {
        case showID = "show_id"
        case providerID = "provider_id"
        case providerName = "provider_name"
        case providerLogoPath = "provider_logo_path"
        case updatedBy = "updated_by"
        case updatedAt = "updated_at"
    }
}
