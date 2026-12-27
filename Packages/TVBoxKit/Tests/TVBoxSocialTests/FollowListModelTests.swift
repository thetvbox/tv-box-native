import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct FollowListModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.member(username: "ada", isOpen: true)
    private let ben = DataFixtures.member(username: "ben", isOpen: true)
    private let backend = FakeMembersBackend()
    private let follows = FakeFollowsBackend()
    private let directory: MembersModel

    init() {
        backend.members = [ada, ben]
        follows.open = [ada.id, ben.id]
        directory = MembersModel(backend: backend, follows: FollowStore(backend: follows, userID: me), userID: me)
    }

    private func makeModel(of memberID: UUID, followers: Bool) -> FollowListModel {
        FollowListModel(of: memberID, followers: followers, isMine: memberID == me, directory: directory, backend: follows)
    }

    @Test func unfollowingSomeoneLeavesTheirRowToFollowThemAgain() async {
        follows.follows = [DataFixtures.follow(follower: me, followed: ada.id)]
        let model = makeModel(of: me, followers: false)
        await model.load()
        #expect(model.people == [ada])

        await directory.unfollow(ada)
        await directory.follow(ben)
        #expect(model.people == [ben, ada])
    }

    @Test func aRemovedFollowerLeavesTheList() async {
        follows.follows = [DataFixtures.follow(follower: ada.id, followed: me)]
        let model = makeModel(of: me, followers: true)
        await model.load()
        #expect(model.people == [ada])

        await directory.removeFollower(ada)
        #expect(model.people.isEmpty)
    }

    @Test func someoneElsesListComesFromTheServer() async {
        follows.lists = [ada.id: [ben]]
        let model = makeModel(of: ada.id, followers: true)
        await model.load()
        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.people == [ben])
    }

    @Test func failuresSayWhyAndACancelledReadStartsOver() async {
        await directory.load()
        follows.failure = TestError()
        let model = makeModel(of: ada.id, followers: false)
        await model.load()
        #expect(model.phase == .failed)
        #expect(model.errorMessage != nil)

        follows.failure = CancellationError()
        await model.load()
        #expect(model.phase == .idle)

        backend.failure = TestError()
        let unread = MembersModel(backend: backend, follows: FollowStore(backend: follows, userID: me), userID: me)
        let mine = FollowListModel(of: me, followers: true, isMine: true, directory: unread, backend: follows)
        await mine.load()
        #expect(mine.phase == .failed)
        #expect(mine.errorMessage != nil)
    }
}
