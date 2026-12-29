import Foundation
import Testing
import TVBoxData
@testable import TVBoxProfile
import TVBoxTestSupport

@MainActor
struct RatingRoundTests {
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let seasonRatings = FakeSeasonRatingBackend()
    private let watched = FakeWatchedBackend()

    private func makeModel() async -> ProfileModel {
        watched.summaries = [
            DataFixtures.showSummary(show: 1, name: "Severance", watched: 9, total: 9),
            DataFixtures.showSummary(show: 2, name: "The Bear", watched: 8, total: 8),
            DataFixtures.showSummary(show: 3, name: "Andor", watched: 24, total: 24)
        ]
        let library = UserLibrary(userID: DataFixtures.userID, backends: .fakes(
            watched: watched, ratings: ratings, seasonRatings: seasonRatings
        ))
        let tmdb = FakeTmdbService()
        let catalog = ShowCatalog(tmdb: tmdb, tvmaze: FakeTvmazeService(), splits: FakeSeasonSplitBackend())
        let streaming = StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend())
        let services = ProfileServices(watched: watched, catalog: catalog, streaming: streaming, region: "US")
        let model = ProfileModel(library: library, services: services)
        await model.load()
        return model
    }

    @Test func pickingStarsSavesNothingUntilRateIsPressed() async throws {
        let model = await makeModel()
        let show = try #require(model.unrated.first)
        let round = model.ratingRound(from: show)
        #expect(!round.canSave)

        round.picked = 4
        #expect(model.unrated.count == 3)
        #expect(round.canSave)

        await round.save()
        #expect(model.unrated.count == 2)
        #expect(model.stats.showsRated == 1)
        #expect(model.undo.current?.message == "Rated \(show.showName)")
        #expect(round.savedCount == 1)
    }

    @Test func theRoundStartsAtTheShowTappedAndComesBackRoundToTheRest() async {
        let model = await makeModel()
        let waiting = model.unrated
        let round = model.ratingRound(from: waiting[1])

        #expect(round.entries.map(\.id) == [waiting[1], waiting[2], waiting[0]].map(\.showID))
        round.picked = 3
        round.skip()
        #expect(round.current?.id == waiting[2].showID)
        #expect(round.picked == nil, "stars picked for one show aren't the next one's")
        round.picked = 5
        await round.save()
        #expect(round.hasMore == false)
        #expect(!round.isOver)
        round.skip()
        #expect(round.isOver)
        #expect(model.stats.showsRated == 1, "a show passed over stays unrated")
        #expect(round.current?.id == waiting[0].showID, "the last show stays while the page closes")
    }

    @Test func aRatingThatDoesNotSaveKeepsTheShowAndItsStarsOnScreen() async {
        let model = await makeModel()
        let round = model.ratingRound(from: model.unrated[0])
        ratings.failure = TestError()
        round.picked = 4

        await round.save()

        #expect(round.position == 0)
        #expect(round.picked == 4)
        #expect(round.errorMessage != nil)
        round.dismissError()
        #expect(round.errorMessage == nil)
    }

    @Test func aShowBeingSavedCannotBePassedOver() async {
        let model = await makeModel()
        let round = model.ratingRound(from: model.unrated[0])
        let gate = AsyncGate()
        ratings.gate = gate
        round.picked = 4

        let saving = Task { await round.save() }
        await gate.arrival()
        #expect(round.isSaving)
        round.skip()
        #expect(round.position == 0)
        await gate.open()
        await saving.value

        #expect(round.position == 1)
    }

    @Test func aRatedShowCanBeRatedAgainOrLoseItsStars() async throws {
        ratings.rows = [DataFixtures.showRating(show: 1, name: "Severance", rating: 5)]
        let model = await makeModel()
        let round = model.ratingRound(changing: try #require(ratings.rows.first))
        #expect(round.picked == 5)
        #expect(!round.canSave, "the same stars say nothing new")

        round.picked = 4.5
        await round.save()
        #expect(round.isOver)
        #expect(model.rated.rows.first?.rating == 4.5)

        let removal = model.ratingRound(changing: try #require(model.rated.rows.first))
        removal.picked = nil
        #expect(removal.isRemoving)
        await removal.save()
        #expect(model.rated.rows.isEmpty)
        #expect(model.undo.current?.message == "Rating removed")
    }

    @Test func aShowRatedOnlyByItsSeasonsStartsFromTheirAverage() async throws {
        seasonRatings.ratings = [DataFixtures.seasonRating(show: 1, name: "Severance", season: 1, rating: 4.5)]
        let model = await makeModel()

        let round = model.ratingRound(changing: try #require(model.rated.rows.first))

        #expect(round.picked == nil)
        #expect(round.current?.estimate == 4.5)
        #expect(!round.canSave)
    }

    @Test func aRoundWithNothingToRateIsOverAtOnce() async {
        let model = await makeModel()
        let round = RatingRound(entries: [], library: model.library)
        #expect(round.isOver)
        #expect(round.current == nil)
        await round.save()
        #expect(round.savedCount == 0)
    }
}
