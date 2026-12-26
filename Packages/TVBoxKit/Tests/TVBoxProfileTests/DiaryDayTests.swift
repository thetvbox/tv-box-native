import Foundation
import Testing
import TVBoxData
import TVBoxProfile
import TVBoxTestSupport

struct DiaryDayTests {
    @Test func entriesAreSplitByDayNewestFirst() {
        let entries = DiaryBuilder.entries(ratings: [], watched: [
            DataFixtures.episode(show: 1, at: "2026-04-01T20:00:00Z"), DataFixtures.episode(show: 2, at: "2026-04-02T09:00:00Z")
        ], rewatches: [], calendar: .utc)

        let days = DiaryDay.group(entries, calendar: .utc)

        #expect(days.map { $0.entries.map(\.showID) } == [[2], [1]])
        #expect(days.first?.day == DataFixtures.date("2026-04-02T00:00:00Z"))
    }
}
