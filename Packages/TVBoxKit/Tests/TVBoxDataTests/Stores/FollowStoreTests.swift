import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct FollowStoreTests {
    private let me = DataFixtures.userID
    private let ada = UUID()
    private let ben = UUID()

    private func makeStore(_ follows: [Follow] = []) -> (FollowStore, FakeFollowsBackend) {
        let backend = FakeFollowsBackend(follows: follows)
        backend.open = [ada, ben]
        return (FollowStore(backend: backend, userID: me), backend)
    }

    @Test func loadingReadsBothDirections() async {
        let (store, _) = makeStore([
            DataFixtures.follow(follower: me, followed: ada),
            DataFixtures.follow(follower: ben, followed: me)
        ])

        await store.load()

        #expect(store.phase == .loaded)
        #expect(store.isFollowing(ada))
        #expect(!store.isFollowing(ben))
        #expect(store.followsYou(ben))
        #expect(!store.followsYou(ada))
    }

    @Test func pagesOpeningTogetherReadFollowsOnce() async {
        let (store, backend) = makeStore()
        async let activity: Void = store.load(.unlessRecent)
        async let people: Void = store.load(.unlessRecent)
        _ = await (activity, people)

        #expect(backend.followingReads == 1)
        await store.load()
        #expect(backend.followingReads == 2)
    }

    @Test func aFailedLoadSaysWhy() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.load()

        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func followingShowsAtOnceAndSaves() async {
        let (store, backend) = makeStore()

        #expect(await store.follow(ada, isOpen: true, at: .now))
        #expect(store.isFollowing(ada))
        #expect(backend.follows.count == 1)

        #expect(await store.follow(ada, isOpen: true, at: .now))
        #expect(await store.follow(me, isOpen: true, at: .now))
        #expect(store.following.count == 1)
    }

    @Test func aFollowThatDoesntSaveIsTakenBack() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        #expect(!(await store.follow(ada, isOpen: true, at: .now)))
        #expect(!store.isFollowing(ada))
        #expect(store.saveError != nil)
        store.dismissSaveError()
        #expect(store.saveError == nil)
    }

    @Test func unfollowingCanBeUndone() async {
        let (store, backend) = makeStore([DataFixtures.follow(follower: me, followed: ada)])
        await store.load()

        #expect(await store.unfollow(ada, undoMessage: "Unfollowed ada"))
        #expect(!store.isFollowing(ada))
        #expect(backend.unfollowed == [ada])
        #expect(store.undo.current?.message == "Unfollowed ada")

        await store.undo.perform()
        #expect(store.isFollowing(ada))
        #expect(await store.unfollow(ben))
    }

    @Test func anUnfollowThatDoesntSaveIsPutBack() async {
        let (store, backend) = makeStore([DataFixtures.follow(follower: me, followed: ada)])
        await store.load()
        backend.failure = TestError()

        #expect(!(await store.unfollow(ada)))
        #expect(store.isFollowing(ada))
        #expect(store.saveError != nil)
    }

    @Test func aReadWhileAFollowIsSavingKeepsItAndUnfollowWaitsForIt() async {
        let (store, backend) = makeStore([DataFixtures.follow(follower: me, followed: ben)])
        let gate = AsyncGate()
        backend.gate = gate
        let following = Task { await store.follow(ada, isOpen: true, at: .now) }
        await gate.arrival()

        await store.load()
        #expect(store.isFollowing(ada))
        #expect(store.isFollowing(ben))
        #expect(await store.unfollow(ada))
        #expect(store.isFollowing(ada))
        await gate.open()

        #expect(await following.value)
        #expect(store.following.filter { $0.followedID == ada }.count == 1)
    }

    @Test func aReadWhileAnUnfollowIsSavingKeepsItGoneAndFollowWaitsForIt() async {
        let (store, backend) = makeStore([DataFixtures.follow(follower: me, followed: ada)])
        await store.load()
        let gate = AsyncGate()
        backend.gate = gate
        let unfollowing = Task { await store.unfollow(ada) }
        await gate.arrival()

        await store.load()
        #expect(!store.isFollowing(ada))
        #expect(await store.follow(ada, isOpen: true, at: .now))
        #expect(!store.isFollowing(ada))
        await gate.open()

        #expect(await unfollowing.value)
        #expect(!store.isFollowing(ada))
    }

    @Test func anUndoThatDoesntSaveSaysWhy() async {
        let (store, backend) = makeStore([DataFixtures.follow(follower: me, followed: ada)])
        await store.load()
        await store.unfollow(ada, undoMessage: "Unfollowed ada")
        backend.failure = TestError()

        await store.undo.perform()

        #expect(!store.isFollowing(ada))
        #expect(store.saveError != nil)
    }
}

/// Asking to follow someone who chooses who follows them, and answering those who ask.
@MainActor
struct FollowRequestTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.member(username: "ada")
    private let ben = DataFixtures.member(username: "ben")
    private let backend = FakeFollowsBackend()

    private func loadedStore() async -> FollowStore {
        let store = FollowStore(backend: backend, userID: me)
        await store.load()
        return store
    }

    @Test func askingShowsRequestedUntilTheyLetTheMemberIn() async {
        let store = await loadedStore()

        #expect(await store.follow(ada.id, isOpen: false, at: .now))
        #expect(store.state(of: ada.id) == .requested)
        #expect(!store.isFollowing(ada.id))
        #expect(await store.follow(ada.id, isOpen: false, at: .now))
        #expect(backend.asks == [ada.id])

        backend.asked = []
        backend.follows = [DataFixtures.follow(follower: me, followed: ada.id)]
        await store.load()
        #expect(store.state(of: ada.id) == .following)
    }

    @Test func theServersAnswerWinsOverWhatWasExpected() async {
        let store = await loadedStore()
        backend.open = [ada.id]

        #expect(await store.follow(ada.id, isOpen: false, at: .now))
        #expect(await store.follow(ben.id, isOpen: true, at: .now))

        #expect(store.state(of: ada.id) == .following)
        #expect(store.state(of: ben.id) == .requested)
    }

    @Test func aRequestCanBeTakenBackAndComesBackIfThatDoesntSave() async {
        backend.asked = [ada.id]
        let store = await loadedStore()
        backend.failure = TestError()

        #expect(!(await store.takeBackRequest(to: ada.id)))
        #expect(store.state(of: ada.id) == .requested)
        #expect(store.saveError != nil)

        backend.failure = nil
        #expect(await store.takeBackRequest(to: ada.id))
        #expect(store.state(of: ada.id) == .none)
        #expect(await store.takeBackRequest(to: ada.id))
    }

    @Test func lettingSomeoneInMakesThemAFollowerAndTurningThemDownDoesNot() async {
        backend.requests = [ada, ben]
        let store = await loadedStore()

        #expect(await store.answerRequest(from: ada, accept: true, at: .now))
        #expect(await store.answerRequest(from: ben, accept: false, at: .now))

        #expect(store.requests.isEmpty)
        #expect(store.followsYou(ada.id))
        #expect(!store.followsYou(ben.id))
        #expect(backend.answers == [ada.id: true, ben.id: false])
        #expect(await store.answerRequest(from: ben, accept: true, at: .now))
        #expect(!store.followsYou(ben.id))
    }

    @Test func anAnswerThatDoesntSavePutsTheRequestBackInItsPlace() async {
        backend.requests = [ada, ben]
        let store = await loadedStore()
        backend.failure = TestError()

        #expect(!(await store.answerRequest(from: ada, accept: true, at: .now)))
        #expect(store.requests == [ada, ben])
        #expect(!store.followsYou(ada.id))
    }

    @Test func aFollowerCanBeRemovedAndComesBackIfThatDoesntSave() async {
        backend.follows = [DataFixtures.follow(follower: ada.id, followed: me)]
        let store = await loadedStore()
        backend.failure = TestError()

        #expect(!(await store.removeFollower(ada.id)))
        #expect(store.followsYou(ada.id))

        backend.failure = nil
        #expect(await store.removeFollower(ada.id))
        #expect(!store.followsYou(ada.id))
        #expect(await store.removeFollower(ada.id))
    }

    @Test func unfollowingSomeoneWhoMustBeAskedOffersNoUndo() async {
        backend.follows = [DataFixtures.follow(follower: me, followed: ada.id)]
        let store = await loadedStore()

        #expect(await store.unfollow(ada))
        #expect(store.undo.current == nil)
    }

    @Test func aReadWhileARequestIsTakenBackOrAnsweredKeepsTheChange() async {
        backend.asked = [ada.id]
        backend.requests = [ben]
        let store = await loadedStore()
        let gate = AsyncGate()
        backend.gate = gate
        let takingBack = Task { await store.takeBackRequest(to: ada.id) }
        await gate.arrival()
        let answering = Task { await store.answerRequest(from: ben, accept: false, at: .now) }
        while !store.requests.isEmpty { await Task.yield() }

        await store.load()
        #expect(store.state(of: ada.id) == .none)
        #expect(store.requests.isEmpty)
        #expect(await store.follow(ada.id, isOpen: false, at: .now))
        #expect(backend.asks.isEmpty)

        await gate.open()
        #expect(await takingBack.value)
        #expect(await answering.value)
    }

    @Test func aRequestStillBeingSentCantBeTakenBackYet() async {
        let store = await loadedStore()
        let gate = AsyncGate()
        backend.gate = gate
        let asking = Task { await store.follow(ada.id, isOpen: false, at: .now) }
        await gate.arrival()

        #expect(await store.takeBackRequest(to: ada.id))
        #expect(store.state(of: ada.id) == .requested)
        await gate.open()
        #expect(await asking.value)
        #expect(backend.asked == [ada.id])
    }
}
