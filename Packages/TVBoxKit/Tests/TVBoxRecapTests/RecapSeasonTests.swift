import Foundation
import Testing
import TVBoxData
import TVBoxRecap
import TVBoxTestSupport

struct RecapSeasonTests {
    @Test(arguments: [
        ("2026-11-30T23:59:59Z", nil), ("2026-12-01T00:00:00Z", 2026), ("2026-12-31T23:59:59Z", 2026),
        ("2027-01-01T00:00:00Z", 2026), ("2027-01-31T23:59:59Z", 2026), ("2027-02-01T00:00:00Z", nil), ("2027-07-15T12:00:00Z", nil)
    ])
    func aYearIsLookedBackOnFromDecemberThroughTheNextJanuary(day: String, year: Int?) {
        #expect(RecapSeason.year(on: DataFixtures.date(day), calendar: .utc) == year)
    }
}
