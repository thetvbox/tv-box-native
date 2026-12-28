import Foundation
import Testing
import TVBoxData
import TVBoxRecap
import TVBoxTestSupport

@MainActor
struct RecapModelTests {
    private let source = RecapSource(
        ratings: [DataFixtures.showRating(show: 1, name: "Severance", rating: 5, at: "2026-03-01T12:00:00Z")],
        seasonRatings: [],
        summaries: [DataFixtures.showSummary(show: 2, name: "Andor", watched: 1, total: 1, lastWatchedAt: "2026-04-01T12:00:00Z")],
        watched: [DataFixtures.episode(show: 2, name: "Andor", at: "2026-04-01T12:00:00Z")],
        rewatches: [DataFixtures.rewatch(show: 2, name: "Andor", at: "2024-05-01T12:00:00Z")]
    )

    @Test func theReviewOpensOnTheLatestYearAndAnotherCanBePicked() {
        let model = RecapModel(source: source, calendar: .utc)

        #expect(model.years == [2026, 2024])
        #expect(model.recap?.year == 2026)
        #expect(model.recap?.finished.map(\.showName) == ["Andor"])
        model.select(2024)
        #expect(model.recap?.rewatchCount == 1)
        model.select(1999)
        #expect(model.recap?.year == 2024)
    }

    @Test func nothingTrackedHasNoYearToLookBackOn() {
        let model = RecapModel(source: RecapSource(ratings: [], seasonRatings: [], summaries: [], watched: [], rewatches: []))

        #expect(model.years.isEmpty)
        #expect(model.recap == nil)
    }
}
