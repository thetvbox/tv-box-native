import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct CompareModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.otherUserID
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let seasonRatings = FakeSeasonRatingBackend()
    private let tmdb = FakeTmdbService()

    private func makeModel(theirID: UUID? = nil) -> CompareModel {
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        return CompareModel(myID: me, theirID: theirID ?? ada, ratings: ratings, seasonRatings: seasonRatings, catalog: catalog)
    }

    @Test func sharedShowsComeBiggestDifferenceFirstWithAMatchPercent() async throws {
        ratings.rows = [
            DataFixtures.showRating(user: me, show: 1, name: "Andor", rating: 5),
            DataFixtures.showRating(user: ada, show: 1, name: "Andor", rating: 5),
            DataFixtures.showRating(user: me, show: 2, name: "Lost", rating: 0.5),
            DataFixtures.showRating(user: ada, show: 2, name: "Lost", rating: 5),
            DataFixtures.showRating(user: me, show: 3, name: "Bluey", rating: 4),
            DataFixtures.showRating(user: ada, show: 3, name: "Bluey", rating: 3),
            DataFixtures.showRating(user: me, show: 4, name: "Mine Only", rating: 3),
            DataFixtures.showRating(user: ada, show: 5, name: "Hers Only", rating: 2),
            DataFixtures.showRating(user: ada, show: 6, name: "Hers Too", rating: 2)
        ]
        let model = makeModel()

        await model.load()

        let comparison = try #require(model.comparison)
        #expect(comparison.shared.map(\.showName) == ["Lost", "Bluey", "Andor"])
        #expect(comparison.shared.first?.difference == 4.5)
        #expect(comparison.shared.first?.id == 2)
        #expect(comparison.matchPercent == 59)
        #expect(comparison.onlyMine == 1)
        #expect(comparison.onlyTheirs == 2)
        #expect(comparison.mine.average == 3.125)
        #expect(!model.isSelf)
    }

    @Test func aShowRatedByItsSeasonsIsComparedToo() async {
        ratings.rows = [DataFixtures.showRating(user: ada, show: 1, name: "Andor", rating: 5)]
        seasonRatings.ratings = [
            DataFixtures.seasonRating(user: me, show: 1, name: "Andor", season: 1, rating: 4),
            DataFixtures.seasonRating(user: me, show: 1, name: "Andor", season: 2, rating: 5)
        ]
        let model = makeModel()

        await model.load()

        #expect(model.comparison?.shared.map(\.mine) == [4.5])
        #expect(model.comparison?.shared.map(\.theirs) == [5])
    }

    @Test func noSharedShowsMeansNoMatchYet() async {
        ratings.rows = [DataFixtures.showRating(user: me, show: 1), DataFixtures.showRating(user: ada, show: 2)]
        let model = makeModel()

        await model.load()

        #expect(model.comparison?.shared.isEmpty == true)
        #expect(model.comparison?.matchPercent == nil)
    }

    @Test func genresAreEachMembersShareOfRatedShowsMostRatedFirst() async {
        ratings.rows = [
            DataFixtures.showRating(user: me, show: 1),
            DataFixtures.showRating(user: me, show: 2),
            DataFixtures.showRating(user: ada, show: 2),
            DataFixtures.showRating(user: ada, show: 3)
        ]
        tmdb.configure { answers in
            answers.details[1] = TmdbFixtures.showDetail(id: 1, genres: [(18, "Drama")])
            answers.details[2] = TmdbFixtures.showDetail(id: 2, genres: [(18, "Drama"), (35, "Comedy")])
            answers.details[3] = TmdbFixtures.showDetail(id: 3, genres: [(99, "Documentary")])
        }
        let model = makeModel()

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.genres.map(\.genre.name) == ["Drama", "Comedy", "Documentary"])
        #expect(model.genres.first?.mine == 1)
        #expect(model.genres.first?.theirs == 0.5)
        #expect(model.genres.last?.id == 99)
    }

    @Test func theComparisonShowsBeforeItsGenresAndACutShortGenreReadResumes() async {
        ratings.rows = [DataFixtures.showRating(user: me, show: 1), DataFixtures.showRating(user: ada, show: 1)]
        tmdb.configure { $0.details[1] = TmdbFixtures.showDetail(id: 1, genres: [(18, "Drama")]) }
        let model = makeModel()

        let reading = Task { await model.load() }
        reading.cancel()
        await reading.value

        #expect(model.phase == .loaded)
        #expect(model.comparison != nil)
        #expect(model.genresPhase == .idle)
        #expect(model.genres.isEmpty)
        await model.load()
        #expect(model.genresPhase == .loaded)
        #expect(model.genres.map(\.genre.name) == ["Drama"])
    }

    @Test func comparingWithYourselfReadsNothing() async {
        let model = makeModel(theirID: me)

        await model.load()

        #expect(model.isSelf)
        #expect(model.phase == .idle)
    }

    @Test func aFailedReadCanBeTriedAgain() async {
        ratings.failure = TestError()
        let model = makeModel()
        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        ratings.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
    }

    @Test func aReadCutShortIsReadAgainNextTime() async {
        ratings.failure = CancellationError()
        let model = makeModel()

        await model.load()

        #expect(model.phase == .idle)
        #expect(model.loadError == nil)
    }
}
