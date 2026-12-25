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
            omdb: harness.omdb,
            tomatoes: harness.tomatoes,
            tvmaze: harness.tvmaze,
            streaming: StreamingResolver(tmdb: harness.tmdb, overrides: harness.overrides),
            overrides: harness.overrides,
            showRatings: harness.ratings,
            seasonRatings: harness.seasonRatings,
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
