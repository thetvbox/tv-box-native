import Foundation
import Supabase

/// Blocks in the `blocks` table and reports in `member_reports`, which members can add to but not read.
public nonisolated final class SupabaseMemberSafetyBackend: MemberSafetyBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchBlocked(by userID: UUID) async throws -> [UUID] {
        let rows: [BlockRow] = try await SupabaseRows.rows(
            client.from(DataSchema.Table.blocks)
                .select(DataSchema.Column.blockedID)
                .eq(DataSchema.Column.blockerID, value: userID)
        )
        return rows.map(\.blockedID)
    }

    public func block(_ memberID: UUID, by userID: UUID) async throws {
        try await client.from(DataSchema.Table.blocks)
            .insert([DataSchema.Column.blockerID: userID, DataSchema.Column.blockedID: memberID], returning: .minimal)
            .execute()
    }

    public func unblock(_ memberID: UUID, by userID: UUID) async throws {
        try await client.from(DataSchema.Table.blocks)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.blockerID, value: userID)
            .eq(DataSchema.Column.blockedID, value: memberID)
            .execute()
    }

    public func report(_ memberID: UUID, reason: MemberReportReason, details: String?) async throws {
        try await client.from(DataSchema.Table.memberReports)
            .insert(ReportRow(reportedID: memberID, reason: reason.rawValue, details: details), returning: .minimal)
            .execute()
    }
}

private nonisolated struct BlockRow: Decodable {
    let blockedID: UUID

    enum CodingKeys: String, CodingKey {
        case blockedID = "blocked_id"
    }
}

private nonisolated struct ReportRow: Encodable {
    let reportedID: UUID
    let reason: String
    let details: String?

    enum CodingKeys: String, CodingKey {
        case reportedID = "reported_id"
        case reason
        case details
    }
}
