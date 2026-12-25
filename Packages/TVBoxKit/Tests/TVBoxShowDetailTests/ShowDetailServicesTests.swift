import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxShowDetail

@MainActor
struct ShowDetailServicesTests {
    /// How far a clock read during the test may sit from the moment it checks against.
    private let readingTolerance: TimeInterval = 60

    @Test func aShowReadsTheRealClockUnlessToldOtherwise() {
        let harness = ShowDetailHarness()
        let services = ShowDetailServices(
            catalog: ShowCatalog(tmdb: harness.tmdb, tvmaze: harness.tvmaze, splits: harness.splits),
            tmdb: harness.tmdb,
            scores: harness.scoreBook,
            tvmaze: harness.tvmaze,
            streaming: StreamingResolver(tmdb: harness.tmdb, overrides: harness.overrides),
            overrides: harness.overrides,
            groupRatings: harness.groupRatings,
            groupWatched: harness.watched,
            guide: harness.guide,
            region: ShowDetailHarness.region
        )

        #expect(abs(services.now().timeIntervalSinceNow) < readingTolerance)
    }

    @Test func aShowShownOverAnotherTabOffersTheMembersOwnUndo() {
        let harness = ShowDetailHarness()

        #expect(harness.model().undo === harness.library.undo)
    }
}
