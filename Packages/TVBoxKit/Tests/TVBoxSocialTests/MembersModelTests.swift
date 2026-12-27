import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct MembersModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.member(username: "ada", firstName: "Ada", isOpen: true)
    private let ben = DataFixtures.member(username: "ben", displayName: "Benjamin")
    private let backend = FakeMembersBackend()
    private let followsBackend = FakeFollowsBackend()

    private func makeModel() -> (MembersModel, FollowStore) {
        followsBackend.open = [ada.id]
        let follows = FollowStore(backend: followsBackend, userID: me)
        return (MembersModel(backend: backend, follows: follows, userID: me), follows)
    }

    @Test func followsAreReadBothWaysAndResolvedToMembers() async {
        backend.members = [ada, ben]
        followsBackend.follows = [
            DataFixtures.follow(follower: me, followed: ada.id),
            DataFixtures.follow(follower: ben.id, followed: me)
        ]
        let (model, _) = makeModel()
        await model.load()

        #expect(model.state(of: ada) == .following)
        #expect(model.state(of: ben) == .none)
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
        #expect(model.state(of: ada) == .following)
        await model.unfollow(ada)
        #expect(model.state(of: ada) == .none)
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

    @Test func whoseShowsCanBeSeenIsYoursTheOpenOnesAndThoseWhoLetYouIn() async {
        let (you, grace) = (DataFixtures.member(id: me, username: "you"), DataFixtures.member(username: "grace"))
        backend.members = [you, ada, ben, grace]
        followsBackend.follows = [DataFixtures.follow(follower: me, followed: grace.id)]
        let (model, _) = makeModel()
        await model.load()

        #expect([you, ada, grace].allSatisfy(model.canSee))
        #expect(!model.canSee(ben))
        await model.follow(ben)
        #expect(!model.canSee(ben), "asking isn't being let in")
    }

    @Test func someoneMetBySearchingIsKnownOnceFollowed() async {
        let (model, _) = makeModel()
        await model.load()

        await model.follow(ada)

        #expect(model.following == [ada])
    }

    @Test func followersNotFollowedYetCanBeFollowedBack() async {
        backend.members = [ada, ben]
        followsBackend.follows = [ada, ben].map { DataFixtures.follow(follower: $0.id, followed: me) }
        let (model, _) = makeModel()
        await model.load()
        #expect(Set(model.toFollowBack) == [ada, ben])

        await model.follow(ben)
        #expect(model.toFollowBack == [ada])
    }

    @Test func aPushAboutFollowingReadsWhoAsked() async {
        let (model, _) = makeModel()
        await model.load()
        followsBackend.requests = [ben]

        await model.refreshFollows()

        #expect(model.requests == [ben])
        #expect(model.member(ben.id) == ben)
    }

    @Test func aReadCutShortIsReadAgainNextTime() async {
        backend.failure = CancellationError()
        let (model, _) = makeModel()

        await model.load()

        #expect(model.phase == .idle)
        #expect(model.loadError == nil)
    }

    @Test func someonePrivateIsAskedAndTheRequestCanBeTakenBack() async {
        backend.members = [ben]
        let (model, _) = makeModel()
        await model.load()

        await model.follow(ben)
        #expect(model.state(of: ben) == .requested)
        await model.takeBackRequest(to: ben)
        #expect(model.state(of: ben) == .none)
    }

    @Test func lettingSomeoneInAddsThemToThePeopleKnownAndTheyCanBeRemoved() async {
        followsBackend.requests = [ben]
        let (model, _) = makeModel()
        await model.load()
        #expect(model.requests == [ben])

        await model.answerRequest(from: ben, accept: true)
        #expect(model.requests.isEmpty)
        #expect(model.followers == [ben])

        await model.removeFollower(ben)
        #expect(model.followers.isEmpty)
    }
}
