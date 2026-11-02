import Foundation
import Testing
@testable import TVBoxNotifications

struct NotificationDayTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func notification(hoursAgo: Double) -> AppNotification {
        AppNotification(
            id: UUID(), userID: UUID(), actorID: UUID(), actorUsername: "ada", kind: .follow,
            createdAt: now.addingTimeInterval(-hoursAgo * 3_600)
        )
    }

    @Test func groupsIntoTodayYesterdayAndEarlierDaysNewestFirst() {
        let earlierToday = notification(hoursAgo: 2)
        let latest = notification(hoursAgo: 0)
        let yesterday = notification(hoursAgo: 30)
        let lastWeek = notification(hoursAgo: 24 * 6)

        let days = NotificationDay.group([earlierToday, yesterday, lastWeek, latest], calendar: calendar, now: now)

        #expect(days.map(\.label) == [.today, .yesterday, .date(calendar.startOfDay(for: lastWeek.createdAt))])
        #expect(days.first?.items == [latest, earlierToday])
        #expect(days.first?.id == calendar.startOfDay(for: now))
    }

    @Test func nothingMakesNoSections() {
        #expect(NotificationDay.group([], calendar: calendar, now: now).isEmpty)
    }
}
