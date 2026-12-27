import Foundation
import Testing
@testable import TVBoxNotifications

struct OfflineNotificationsBackendTests {
    private let userID = UUID()

    @Test func startsWithThreeUnseenNotifications() async throws {
        let backend = OfflineNotificationsBackend(userID: userID)
        #expect(try await backend.unseenCount(userID: userID) == 3)
        #expect(try await backend.fetchRecent(userID: userID, limit: 1).count == 1)
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).map(\.kind) == [.follow, .showRated, .showFinished])
    }

    @Test func requestsComeFirstWhenAskedFor() async throws {
        let backend = OfflineNotificationsBackend(userID: userID, withRequests: true)
        #expect(try await backend.fetchRecent(userID: userID, limit: 2).map(\.kind) == [.followRequest, .followAccepted])
    }

    @Test func markingSeenThenClearingOldOnesEmptiesIt() async throws {
        let now = Date(timeIntervalSince1970: 1_000)
        let backend = OfflineNotificationsBackend(userID: userID, now: now)

        try await backend.markAllSeen(userID: userID, at: now)
        #expect(try await backend.unseenCount(userID: userID) == 0)
        try await backend.markAllSeen(userID: userID, at: now.addingTimeInterval(5))
        try await backend.deleteSeen(userID: userID, before: now)
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).count == 3)

        try await backend.deleteSeen(userID: userID, before: now.addingTimeInterval(1))
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).isEmpty)
    }

    @Test func deletingOneThenClearingTheRestEmptiesIt() async throws {
        let backend = OfflineNotificationsBackend(userID: userID)
        let first = try #require(try await backend.fetchRecent(userID: userID, limit: 1).first)

        try await backend.delete(userID: userID, ids: [first.id])
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).count == 2)

        try await backend.deleteAll(userID: userID)
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).isEmpty)
    }

    @Test func theSilentBadgeAcceptsAnyCount() async {
        await SilentAppBadge().setCount(3)
    }
}
