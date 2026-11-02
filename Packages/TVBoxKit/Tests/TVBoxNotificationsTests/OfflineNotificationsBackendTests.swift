import Foundation
import Testing
@testable import TVBoxNotifications

struct OfflineNotificationsBackendTests {
    private let userID = UUID()

    @Test func startsWithTwoUnseenNotifications() async throws {
        let backend = OfflineNotificationsBackend(userID: userID)
        #expect(try await backend.unseenCount(userID: userID) == 2)
        #expect(try await backend.fetchRecent(userID: userID, limit: 1).count == 1)
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).map(\.kind) == [.follow, .showRated])
    }

    @Test func markingSeenThenClearingOldOnesEmptiesIt() async throws {
        let now = Date(timeIntervalSince1970: 1_000)
        let backend = OfflineNotificationsBackend(userID: userID, now: now)

        try await backend.markAllSeen(userID: userID, at: now)
        #expect(try await backend.unseenCount(userID: userID) == 0)
        try await backend.markAllSeen(userID: userID, at: now.addingTimeInterval(5))
        try await backend.deleteSeen(userID: userID, before: now)
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).count == 2)

        try await backend.deleteSeen(userID: userID, before: now.addingTimeInterval(1))
        #expect(try await backend.fetchRecent(userID: userID, limit: 10).isEmpty)
    }

    @Test func theSilentBadgeAcceptsAnyCount() async {
        await SilentAppBadge().setCount(3)
    }
}

struct AppNotificationTests {
    @Test func aPosterPathBecomesASmallTmdbPoster() {
        let withPoster = AppNotification(
            id: UUID(), userID: UUID(), actorID: UUID(), actorUsername: "ada", kind: .showRated,
            showPosterPath: "/abc.jpg", createdAt: .now
        )
        #expect(withPoster.posterURL?.absoluteString == "https://image.tmdb.org/t/p/w92/abc.jpg")
        let withoutPoster = AppNotification(
            id: UUID(), userID: UUID(), actorID: UUID(), actorUsername: "ada", kind: .follow, createdAt: .now
        )
        #expect(withoutPoster.posterURL == nil)
    }
}
