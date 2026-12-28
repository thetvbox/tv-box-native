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

    @Test func askingSaysWhetherTheyWereFollowedOrAsked() async throws {
        let server = StubServer { request in
            .json(request.body.contains(self.otherID.uuidString) ? #""requested""# : #""following""#)
        }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        #expect(try await backend.ask(toFollow: otherID) == .requested)
        #expect(try await backend.ask(toFollow: userID) == .following)
        #expect(server.requests.first?.path == "/rest/v1/rpc/ask_to_follow")
    }

    @Test func requestsAreReadAnsweredAndTakenBackThroughTheirFunctions() async throws {
        let person = #"{"id":"\#(otherID.uuidString)","username":"ada","preferred_name":"Ada","avatar_path":null}"#
        let server = StubServer { request in
            switch request.path {
            case "/rest/v1/rpc/requests_to_follow_me", "/rest/v1/rpc/follow_list": .json("[\(person)]")
            case "/rest/v1/rpc/people_i_asked_to_follow": .json(#"["\#(self.otherID.uuidString)"]"#)
            default: .json("true")
            }
        }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        #expect(try await backend.fetchRequests().map(\.firstName) == ["Ada"], "the one name on a card is their first")
        #expect(try await backend.fetchAsked() == [otherID])
        #expect(try await backend.fetchList(of: otherID, followers: true).map(\.username) == ["ada"])
        try await backend.answerRequest(from: otherID, accept: true)
        try await backend.takeBackRequest(to: otherID)
        try await backend.removeFollower(otherID)

        let sent = server.requests.suffix(4)
        let functions = ["follow_list", "answer_follow_request", "take_back_follow_request", "remove_follower"]
        #expect(sent.map(\.path) == functions.map { "/rest/v1/rpc/\($0)" })
        #expect(sent.first?.body.contains(#""p_followers":true"#) == true)
        #expect(sent.dropFirst().first?.body.contains(#""p_accept":true"#) == true)
    }

    @Test func peopleAreFoundByNameAndOpenedByUsername() async throws {
        let card = """
        {"id":"\(otherID.uuidString)","username":"ada","preferred_name":"Ada","avatar_path":null,
        "can_see":false,"followers":12,"following":9}
        """
        let (backend, server) = StubServer.backend(SupabaseMembersBackend.init(client:)) { _ in .json("[\(card)]") }

        #expect(try await backend.find("ad").map(\.username) == ["ada"])
        let opened = try #require(try await backend.fetchCard(username: "ada"))
        #expect(!opened.canSee)
        #expect(!opened.member.isOpen)
        #expect(opened.member.firstName == "Ada")
        let kept = try JSONDecoder().decode(Member.self, from: JSONEncoder().encode(opened.member))
        #expect(kept == opened.member)
        #expect(opened.followerCount == 12)
        #expect(opened.followingCount == 9)
        #expect(server.requests.map(\.path) == ["/rest/v1/rpc/find_members", "/rest/v1/rpc/member_profile"])
        #expect(server.requests.first?.body.contains(#""p_query":"ad""#) == true)

        let (nobody, _) = StubServer.backend(SupabaseMembersBackend.init(client:)) { _ in .json("[]") }
        #expect(try await nobody.fetchCard(username: "gone") == nil)
    }

    @Test func popularShowsComeInOrderWithTotals() async throws {
        let row = #"{"rank":1,"show_id":3,"show_name":"Andor","show_poster_path":null,"members":12}"#
        let (backend, server) = StubServer.backend(SupabasePopularShowsBackend.init(client:)) { _ in .json("[\(row)]") }

        let shows = try await backend.fetchPopular()

        #expect(shows == [PopularShow(rank: 1, showID: 3, name: "Andor", posterPath: nil, memberCount: 12)])
        #expect(shows.first?.id == 3)
        #expect(shows.first?.ref == ShowRef(id: 3, name: "Andor", posterPath: nil))
        #expect(server.requests.first?.path == "/rest/v1/popular_shows")
        #expect(server.requests.first?.query.contains("order=rank.asc") == true)
    }

    @Test func privacyIsReadAndSavedOnTheMembersOwnRow() async throws {
        let (backend, server) = StubServer.backend(SupabasePrivacyBackend.init(client:)) { _ in
            .json(#"{"is_open":true,"is_findable":false}"#)
        }

        #expect(try await backend.fetch(userID: userID) == MemberPrivacy(isOpen: true, isFindable: false))
        try await backend.save(MemberPrivacy(isOpen: false, isFindable: true), userID: userID)

        let saved = try #require(server.requests.last)
        #expect(saved.method == "PATCH")
        #expect(saved.query.contains("id=eq.\(userID.uuidString)"))
        #expect(saved.body.contains(#""is_open":false"#))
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

    @Test func whoSomeMembersFollowIsReadNewestFirst() async throws {
        let rows = [followJSON(follower: userID, followed: otherID), followJSON(follower: otherID, followed: userID)]
        let server = StubServer { _ in .page(rows, total: 2) }
        let backend = SupabaseFollowsBackend(client: server.makeClient())

        let follows = try await backend.fetchFollowing(ofMembers: [userID, otherID])

        #expect(follows.count == 2)
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/follows")
        #expect(request.decodedQuery.contains("follower_id=in.(\(userID.uuidString),\(otherID.uuidString))"))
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
        await #expect(throws: (any Error).self) { try await follows.ask(toFollow: otherID) }
        await #expect(throws: (any Error).self) { try await members.fetchAll() }
    }
}
