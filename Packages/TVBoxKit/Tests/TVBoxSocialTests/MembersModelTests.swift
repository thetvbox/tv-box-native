import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct MembersModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.member(username: "ada", firstName: "Ada")
    private let ben = DataFixtures.member(username: "ben", displayName: "Benjamin")
    private let anna = DataFixtures.member(username: "anna")
    private let numbered = DataFixtures.member(username: "9lives")
    private let backend = FakeMembersBackend()
    private let followsBackend = FakeFollowsBackend()

    private func makeModel() -> (MembersModel, FollowStore) {
        let follows = FollowStore(backend: followsBackend, userID: me)
        return (MembersModel(backend: backend, follows: follows, userID: me), follows)
    }

    @Test func membersAreGroupedByFirstLetterWithOthersLast() async {
        backend.members = [ben, numbered, ada, anna]
        let (model, _) = makeModel()

        await model.load()

        let sections = model.sections(matching: "")
        #expect(sections.map(\.letter) == ["A", "B", "#"])
        #expect(sections.first?.members.map(\.username) == ["ada", "anna"])
        #expect(sections.first?.id == "A")
    }

    @Test func membersFileUnderTheNameTheirRowShows() async {
        let amy = DataFixtures.member(username: "zed", displayName: "Amy")
        backend.members = [ben, amy, ada]
        let (model, _) = makeModel()

        await model.load()

        let sections = model.sections(matching: "")
        #expect(sections.map(\.letter) == ["A", "B"])
        #expect(sections.first?.members.map(\.username) == ["ada", "zed"])
    }

    @Test func searchMatchesUsernamesAndNames() async {
        backend.members = [ada, ben, anna]
        let (model, _) = makeModel()
        await model.load()

        #expect(model.sections(matching: "benj").flatMap(\.members) == [ben])
        #expect(model.sections(matching: " AN ").flatMap(\.members) == [anna])
        #expect(model.sections(matching: "zz").isEmpty)
    }

    @Test func followsAreReadBothWaysAndResolvedToMembers() async {
        backend.members = [ada, ben]
        followsBackend.follows = [
            DataFixtures.follow(follower: me, followed: ada.id),
            DataFixtures.follow(follower: ben.id, followed: me)
        ]
        let (model, _) = makeModel()
        await model.load()

        #expect(model.isFollowing(ada))
        #expect(!model.isFollowing(ben))
        #expect(model.followsYou(ben))
        #expect(model.following == [ada])
        #expect(model.followers == [ben])
        #expect(!model.isMe(ada))
        #expect(model.people([ben.id, UUID(), ada.id]) == [ben, ada])
        #expect(model.member(ben.id) == ben)
    }

    @Test func followingAndUnfollowingWithAnUndo() async {
        backend.members = [ada]
        let (model, follows) = makeModel()
        await model.load()

        await model.follow(ada)
        #expect(model.isFollowing(ada))
        await model.unfollow(ada)
        #expect(!model.isFollowing(ada))
        #expect(follows.undo.current?.message == "Unfollowed @ada")
    }

    @Test func followChangesThatDontSaveSaySo() async {
        backend.members = [ada]
        let (model, _) = makeModel()
        await model.load()
        followsBackend.failure = TestError()

        await model.follow(ada)
        #expect(model.saveError != nil)
        model.dismissSaveError()

        followsBackend.failure = nil
        await model.follow(ada)
        followsBackend.failure = TestError()
        await model.unfollow(ada)
        #expect(model.saveError != nil)
    }

    @Test func aFailedLoadSaysWhyAndARefreshKeepsWhatWasShowing() async {
        backend.failure = TestError()
        let (model, _) = makeModel()

        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        backend.failure = nil
        backend.members = [ada]
        await model.load()
        #expect(model.phase == .loaded)

        backend.failure = TestError()
        await model.refresh()
        #expect(model.phase == .loaded)
        #expect(model.members == [ada])
        #expect(model.loadError != nil)
    }

    @Test func aFailedFollowsLoadFailsTheFirstLoadAndIsReportedOnARefresh() async {
        backend.members = [ada]
        followsBackend.failure = TestError()
        let (model, _) = makeModel()

        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        followsBackend.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
        followsBackend.failure = TestError()
        await model.refresh()
        #expect(model.phase == .loaded)
        #expect(model.loadError != nil)
    }

    @Test func lookingUpSomeoneWhoJoinedLaterReadsTheDirectoryAgain() async {
        backend.members = [ada]
        let (model, _) = makeModel()
        await model.load()
        backend.members = [ada, ben]

        #expect(await model.lookUp(ben.id) == ben)
        #expect(await model.lookUp(ada.id) == ada)
        #expect(await model.lookUp(UUID()) == nil)
    }

    @Test func lookingUpWhileTheDirectoryCannotLoadFindsNoOne() async {
        backend.failure = TestError()
        let (model, _) = makeModel()

        #expect(await model.lookUp(ada.id) == nil)
    }

    @Test func aReadCutShortIsReadAgainNextTime() async {
        backend.failure = CancellationError()
        let (model, _) = makeModel()

        await model.load()

        #expect(model.phase == .idle)
        #expect(model.loadError == nil)
    }

    @Test func aFollowIsTurnedOnThenOffAgain() async {
        backend.members = [ada]
        let (model, _) = makeModel()
        await model.load()

        await model.toggleFollow(ada)
        #expect(model.isFollowing(ada))
        await model.toggleFollow(ada)
        #expect(!model.isFollowing(ada))
    }
}
