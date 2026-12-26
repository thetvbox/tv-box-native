import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct BlockListTests {
    private let userID = DataFixtures.userID
    private let otherID = DataFixtures.otherUserID

    @Test func theBlockedMembersLoadOnce() async {
        let backend = FakeMemberSafetyBackend(blocked: [otherID])
        let list = BlockList(backend: backend, userID: userID)

        await list.load()
        backend.blocked = []
        await list.load()

        #expect(list.phase == .loaded)
        #expect(list.isBlocked(otherID))
    }

    @Test func aFailedLoadSaysWhyAndTriesAgainNextTime() async {
        let backend = FakeMemberSafetyBackend(blocked: [otherID])
        backend.failure = URLError(.notConnectedToInternet)
        let list = BlockList(backend: backend, userID: userID)

        await list.load()
        #expect(list.phase == .failed)
        #expect(list.loadError != nil)

        backend.failure = nil
        await list.load()
        #expect(list.isBlocked(otherID))
        #expect(list.loadError == nil)
    }

    @Test func blockingAndUnblockingUpdateTheList() async {
        let backend = FakeMemberSafetyBackend()
        let list = BlockList(backend: backend, userID: userID)

        #expect(await list.block(otherID))
        #expect(list.isBlocked(otherID))
        #expect(backend.blocked == [otherID])

        #expect(await list.unblock(otherID))
        #expect(!list.isBlocked(otherID))
    }

    @Test func aBlockThatFailsSaysWhyAndChangesNothing() async {
        let backend = FakeMemberSafetyBackend()
        backend.failure = URLError(.notConnectedToInternet)
        let list = BlockList(backend: backend, userID: userID)

        #expect(await !list.block(otherID))
        #expect(!list.isBlocked(otherID))
        #expect(list.saveError != nil)

        list.dismissSaveError()
        #expect(list.saveError == nil)
    }

    @Test func aReportSendsTrimmedDetailsOrNone() async {
        let backend = FakeMemberSafetyBackend()
        let list = BlockList(backend: backend, userID: userID)

        #expect(await list.report(otherID, reason: .spam, details: "  Same list over and over \n"))
        #expect(await list.report(otherID, reason: .other, details: "   "))

        #expect(backend.reports.map(\.details) == ["Same list over and over", nil])
        #expect(backend.reports.map(\.reason) == [.spam, .other])
    }

    @Test func aReadCutShortIsReadAgainNextTime() async {
        let backend = FakeMemberSafetyBackend(blocked: [otherID])
        backend.failure = CancellationError()
        let list = BlockList(backend: backend, userID: userID)

        await list.load()

        #expect(list.phase == .idle)
        #expect(list.loadError == nil)
    }
}
