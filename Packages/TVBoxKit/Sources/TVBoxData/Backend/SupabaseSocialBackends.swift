import Foundation
import Supabase

/// Follows in the `follows` table.
nonisolated final class SupabaseFollowsBackend: FollowsBackend {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func fetchFollowing(userID: UUID) async throws -> [Follow] {
        try await fetch(where: DataSchema.Column.followerID, is: userID)
    }

    func fetchFollowers(userID: UUID) async throws -> [Follow] {
        try await fetch(where: DataSchema.Column.followedID, is: userID)
    }

    func fetchAll(limit: Int) async throws -> [Follow] {
        try await SupabaseRows.paged(maxRows: limit) { [client] from, to in
            client.from(DataSchema.Table.follows)
                .select(count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.createdAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }

    func follow(_ follow: Follow) async throws -> Follow {
        try await SupabaseRows.row(client.from(DataSchema.Table.follows).insert(SupabaseRows.payload(of: follow)).select())
    }

    func unfollow(followerID: UUID, followedID: UUID) async throws {
        try await client.from(DataSchema.Table.follows)
            .delete(returning: .minimal)
            .eq(DataSchema.Column.followerID, value: followerID)
            .eq(DataSchema.Column.followedID, value: followedID)
            .execute()
    }

    private func fetch(where column: String, is userID: UUID) async throws -> [Follow] {
        try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { [client] from, to in
            client.from(DataSchema.Table.follows)
                .select(DataSchema.Select.all, count: SupabaseRows.countOption(from: from))
                .eq(column, value: userID)
                .order(DataSchema.Column.createdAt, ascending: false)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }
}

/// Members in the `users` table, without their emails.
public nonisolated final class SupabaseMembersBackend: MembersBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchAll() async throws -> [Member] {
        try await SupabaseRows.paged(maxRows: DataLimits.activityFetch) { [client] from, to in
            client.from(DataSchema.Table.users)
                .select(DataSchema.Select.member, count: SupabaseRows.countOption(from: from))
                .order(DataSchema.Column.username, ascending: true)
                .order(DataSchema.Column.id)
                .range(from: from, to: to)
        }
    }
}
