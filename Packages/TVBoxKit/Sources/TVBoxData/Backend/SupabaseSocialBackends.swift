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

    func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow] {
        try await SupabaseRows.batched(memberIDs, by: DataLimits.membersPerRequest) { [client] batch in
            try await SupabaseRows.paged(maxRows: DataLimits.groupActivityFetch) { from, to in
                client.from(DataSchema.Table.follows)
                    .select(count: SupabaseRows.countOption(from: from))
                    .in(DataSchema.Column.followerID, values: batch)
                    .order(DataSchema.Column.createdAt, ascending: false)
                    .order(DataSchema.Column.id)
                    .range(from: from, to: to)
            }
        }
    }

    func ask(toFollow memberID: UUID) async throws -> FollowState {
        try await client.rpc(DataSchema.RPC.askToFollow, params: MemberParam(member: memberID)).execute().value
    }

    func fetchAsked() async throws -> [UUID] {
        try await client.rpc(DataSchema.RPC.peopleAsked).execute().value
    }

    func fetchRequests() async throws -> [Member] {
        try await client.rpc(DataSchema.RPC.requestsToFollow).execute().value
    }

    func takeBackRequest(to memberID: UUID) async throws {
        try await client.rpc(DataSchema.RPC.takeBackRequest, params: MemberParam(member: memberID)).execute()
    }

    func answerRequest(from memberID: UUID, accept: Bool) async throws {
        try await client.rpc(DataSchema.RPC.answerRequest, params: AnswerParams(member: memberID, accept: accept)).execute()
    }

    func removeFollower(_ memberID: UUID) async throws {
        try await client.rpc(DataSchema.RPC.removeFollower, params: MemberParam(member: memberID)).execute()
    }

    func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member] {
        try await client.rpc(DataSchema.RPC.followList, params: ListParams(member: memberID, followers: followers)).execute().value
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

/// A member a function is about, under the name the database takes.
private nonisolated struct MemberParam: Encodable, Sendable {
    let member: UUID

    enum CodingKeys: String, CodingKey {
        case member = "p_member"
    }
}

private nonisolated struct AnswerParams: Encodable, Sendable {
    let member: UUID
    let accept: Bool

    enum CodingKeys: String, CodingKey {
        case member = "p_member"
        case accept = "p_accept"
    }
}

private nonisolated struct ListParams: Encodable, Sendable {
    let member: UUID
    let followers: Bool

    enum CodingKeys: String, CodingKey {
        case member = "p_member"
        case followers = "p_followers"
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

    public func find(_ query: String) async throws -> [Member] {
        try await client.rpc(DataSchema.RPC.findMembers, params: [DataSchema.Param.query: query]).execute().value
    }

    public func fetchCard(username: String) async throws -> MemberCard? {
        let found: [MemberCard] = try await client
            .rpc(DataSchema.RPC.memberProfile, params: [DataSchema.Param.username: username]).execute().value
        return found.first
    }
}

/// The week's most watched shows, which the database works out once a day.
public nonisolated final class SupabasePopularShowsBackend: PopularShowsBackend {
    private let client: SupabaseClient

    public init(client: SupabaseClient) {
        self.client = client
    }

    public func fetchPopular() async throws -> [PopularShow] {
        try await SupabaseRows.rows(client.from(DataSchema.Table.popularShows).select().order(DataSchema.Column.rank))
    }
}
