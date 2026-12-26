import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseSocialBackendsTests {
    private let userID = DataFixtures.userID
    private let otherID = DataFixtures.otherUserID

    private nonisolated func followJSON(follower: UUID, followed: UUID) -> String {
        DataFixtures.json([
            "id": UUID().uuidString, "follower_id": follower.uuidString, "followed_id": followed.uuidString,
            "created_at": DataFixtures.defaultDate
        ])
    }

    @Test func followingIsReadByFollowerNewestFirst() async throws {
        let server = StubServer { _ in .json("[\(self.followJSON(follower: self.userID, followed: self.otherID))]") }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        let rows = try await backend.fetchFollowing(userID: userID)

        #expect(rows.first?.followedID == otherID)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/follows")
        #expect(request.query.contains("follower_id=eq.\(userID.uuidString)"))
        #expect(request.query.contains("order=created_at.desc"))
    }

    @Test func followersAreReadByWhoIsFollowed() async throws {
        let server = StubServer { _ in .json("[\(self.followJSON(follower: self.otherID, followed: self.userID))]") }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        let rows = try await backend.fetchFollowers(userID: userID)

        #expect(rows.first?.followerID == otherID)
        #expect(server.requests.first?.query.contains("followed_id=eq.\(userID.uuidString)") == true)
    }

    @Test func followingPostsBothPeopleWithoutServerColumns() async throws {
        let server = StubServer { _ in .json(self.followJSON(follower: self.userID, followed: self.otherID)) }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        let stored = try await backend.follow(Follow.draft(follower: userID, followed: otherID, at: .now))

        #expect(stored.followerID == userID)
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.body.contains(otherID.uuidString))
        #expect(!request.body.contains(#""id":"#))
    }

    @Test func unfollowingDeletesThatOneFollow() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        try await backend.unfollow(followerID: userID, followedID: otherID)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("follower_id=eq.\(userID.uuidString)"))
        #expect(request.query.contains("followed_id=eq.\(otherID.uuidString)"))
    }

    @Test func everyFollowIsReadNewestFirst() async throws {
        let rows = [followJSON(follower: userID, followed: otherID), followJSON(follower: otherID, followed: userID)]
        let server = StubServer { _ in .page(rows, total: 2) }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        let follows = try await backend.fetchAll(limit: DataLimits.groupActivityFetch)

        #expect(follows.count == 2)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/follows")
        #expect(!request.query.contains("follower_id=eq."))
        #expect(request.query.contains("order=created_at.desc"))
    }

    @Test func membersAreReadWithoutEmailsByUsername() async throws {
        let member = DataFixtures.json([
            "id": UUID().uuidString, "username": "ada", "first_name": "Ada", "last_name": NSNull(),
            "preferred_name": NSNull(), "avatar_path": NSNull(), "created_at": DataFixtures.defaultDate
        ])
        let server = StubServer { _ in .json("[\(member)]") }
        let backend = SupabaseMembersBackend(client: server.makeClient())

        let members = try await backend.fetchAll()

        #expect(members.map(\.username) == ["ada"])
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/users")
        #expect(!request.query.contains("email"))
        #expect(request.query.contains("order=username.asc"))
    }

    @Test func aServerErrorSurfaces() async {
        let (follows, _) = StubServer.backend(SupabaseFollowsBackend.init(client:), answering: StubServer.failure)
        let (members, _) = StubServer.backend(SupabaseMembersBackend.init(client:), answering: StubServer.failure)
        await #expect(throws: (any Error).self) { try await follows.fetchFollowing(userID: userID) }
        await #expect(throws: (any Error).self) { try await follows.follow(Follow.draft(follower: userID, followed: otherID, at: .now)) }
        await #expect(throws: (any Error).self) { try await members.fetchAll() }
    }
}
