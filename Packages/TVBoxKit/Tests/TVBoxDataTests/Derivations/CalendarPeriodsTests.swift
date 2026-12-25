import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

struct CalendarPeriodsTests {
    @Test(arguments: [Calendar.Component.day, .year]) func everyDateGetsItsOwnPeriodInAnyOrder(_ component: Calendar.Component) {
        let calendar = Calendar.utc
        var periods = CalendarPeriods(of: component, calendar: calendar)
        let dates = ["2026-03-02T00:00:00Z", "2026-03-01T23:59:59Z", "2026-03-01T08:00:00Z", "2025-12-31T10:00:00Z", "2026-03-02T09:00:00Z"]
            .map { DataFixtures.date($0) }

        for date in dates {
            #expect(periods.start(for: date) == calendar.dateInterval(of: component, for: date)?.start)
        }
    }
}
