import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxHome

@MainActor
struct HomeServicesTests {
    /// How far a clock read during the test may sit from the moment it checks against.
    private let readingTolerance: TimeInterval = 60

    @Test func homeReadsTheRealClockUnlessToldOtherwise() {
        let tmdb = FakeTmdbService()
        let services = HomeServices(
            catalog: ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend()),
            tvmaze: FakeTvmazeService(),
            streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()),
            scores: ScoreBook(trakt: FakeTraktService(), omdb: FakeOmdbService(), tomatoes: FakeRottenTomatoesPages()),
            groupRatings: GroupRatingsBook(shows: FakeShowRowBackend<ShowRating>(), seasons: FakeSeasonRatingBackend()),
            region: HomeHarness.region
        )

        #expect(abs(services.now().timeIntervalSinceNow) < readingTolerance)
    }
}
