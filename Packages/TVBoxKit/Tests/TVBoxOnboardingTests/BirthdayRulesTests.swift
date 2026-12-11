import Foundation
import Testing
@testable import TVBoxOnboarding

struct BirthdayRulesTests {
    @Test func exactlyMinimumAgeIsOldEnough() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 24)))
        let eighteenth = try #require(calendar.date(from: DateComponents(year: 2008, month: 10, day: 24)))
        let dayBefore = try #require(calendar.date(from: DateComponents(year: 2008, month: 10, day: 25)))
        #expect(BirthdayRules.isOldEnough(eighteenth, now: now, calendar: calendar))
        #expect(!BirthdayRules.isOldEnough(dayBefore, now: now, calendar: calendar))
    }

    @Test func futureBirthdayIsRejected() throws {
        let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: .now))
        #expect(!BirthdayRules.isOldEnough(tomorrow))
    }

    @Test func isoDayUsesTheLocalCalendarDay() throws {
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 5, hour: 23, minute: 30)))
        #expect(BirthdayRules.isoDay(date) == "2000-01-05")
    }
}
