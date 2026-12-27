import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct MemberCardModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.member(username: "ada", isOpen: true)
    private let ben = DataFixtures.member(username: "ben")
    private let backend = FakeMembersBackend()
    private let follows = FakeFollowsBackend()

    private func makeDirectory() -> MembersModel {
        MembersModel(backend: backend, follows: FollowStore(backend: follows, userID: me), userID: me)
    }

    @Test func someoneWhoseShowsAreOpenNeedsNoCard() async {
        backend.members = [ada]
        let directory = makeDirectory()
        let model = MemberCardModel(username: "ada", directory: directory, backend: backend)
        #expect(!model.canSee)

        await model.load()

        #expect(model.member == ada)
        #expect(model.canSee)
        #expect(model.card == nil)
        #expect(MemberCardModel(username: "ada", directory: directory, backend: backend).phase == .loaded, "known from the first frame")
    }

    @Test func aStrangerShowsTheirCardUntilTheyLetTheMemberIn() async {
        backend.cards = ["ben": MemberCard(member: ben, canSee: false, followerCount: 4, followingCount: 2)]
        let directory = makeDirectory()
        let model = MemberCardModel(username: "ben", directory: directory, backend: backend)
        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.card?.followerCount == 4)
        #expect(!model.canSee)
        #expect(directory.member(ben.id) == ben)

        follows.follows = [DataFixtures.follow(follower: me, followed: ben.id)]
        await directory.refreshFollows()
        #expect(model.canSee)
    }

    @Test func aNameNobodyHasIsMissing() async {
        let model = MemberCardModel(username: "gone", directory: makeDirectory(), backend: backend)
        #expect(!model.isMissing)
        await model.load()
        #expect(model.isMissing)
    }

    @Test func aFailureSaysWhyWhetherItsTheirCardOrWhoIsKnown() async {
        let cards = CardFailure()
        let model = MemberCardModel(username: "ben", directory: makeDirectory(), backend: cards)
        await model.load()
        #expect(model.phase == .failed)
        #expect(model.errorMessage != nil)

        cards.failure = CancellationError()
        await model.load()
        #expect(model.phase == .idle)

        backend.failure = TestError()
        let unknown = MemberCardModel(username: "ben", directory: makeDirectory(), backend: backend)
        await unknown.load()
        #expect(unknown.phase == .failed)
        #expect(unknown.errorMessage != nil)
    }
}

/// Reads who's known but fails on every card.
private final class CardFailure: MembersBackend, @unchecked Sendable {
    var failure: any Error = TestError()

    func fetchAll() async throws -> [Member] { [] }

    func find(_ query: String) async throws -> [Member] { [] }

    func fetchCard(username: String) async throws -> MemberCard? { throw failure }
}
