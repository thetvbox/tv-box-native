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

    @Test func aFailedLoadSaysWhy() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.load()

        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func followingShowsAtOnceAndSaves() async {
        let (store, backend) = makeStore()

        #expect(await store.follow(ada, at: .now))
        #expect(store.isFollowing(ada))
        #expect(backend.follows.count == 1)

        #expect(await store.follow(ada, at: .now))
        #expect(await store.follow(me, at: .now))
        #expect(store.following.count == 1)
    }

    @Test func aFollowThatDoesntSaveIsTakenBack() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        #expect(!(await store.follow(ada, at: .now)))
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
        let following = Task { await store.follow(ada, at: .now) }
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
        #expect(await store.follow(ada, at: .now))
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
