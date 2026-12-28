import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

@MainActor
struct PicksModelTests {
    private let bench = PicksHarness()

    @Test func whatsPopularNowInTheMembersGenresComesFirstWithTheFactsBehindIt() async throws {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            answers.details[10] = TmdbFixtures.showDetail(id: 10, name: "Charted", genres: [(80, "Crime")])
            answers.recommended = [
                1: [
                    listed(11, "Recommended", began: "2025-09-01"), listed(1, "The Wire"), listed(12, "Ancient", began: "2009-01-01")
                ]
            ]
            answers.discovered = [listed(13, "Fresh")]
        }
        let top = [ChartShow(tmdbID: 404, title: "Gone"), ChartShow(tmdbID: 10, title: "Charted")]
        let chart = ServiceChart(service: "netflix", name: "Netflix", top: top)
        let model = bench.model()
        #expect(!model.isShown, "nothing is known about the member yet")

        await model.load(from: bench.sources(trending: [listed(14, "Trending Comedy", genres: [35])], charts: [chart]))

        #expect(model.phase == .loaded)
        #expect(model.isShown)
        #expect(Set(model.picks.map(\.id)) == [10, 11, 13, 14], "tracked shows and old ones stay out")
        let charted = try #require(model.picks.first)
        #expect(charted.id == 10)
        #expect(charted.heat == .chart(place: 2, service: "Netflix"))
        #expect(charted.link == .genre("Crime"))
        #expect(charted.genres == ["Crime"])
        #expect(model.picks.first { $0.id == 11 }?.link == .watched(ShowRef(id: 1, name: "The Wire", posterPath: nil)))
        #expect(model.picks.first { $0.id == 11 }?.heat == .new)
        #expect(model.picks.first { $0.id == 14 }?.heat == .trending)
        #expect(model.leanings.first == "Crime")
        #expect(model.streamingServices.count == 2)
        #expect(model.genres.first == PicksHarness.crime)
        #expect(Set(bench.tmdb.queryCalls.first?.providerIDs ?? []) == [8, 350], "new shows only count where they can be watched")
    }

    @Test func aMemberWithNothingWatchedSeesNoShelfUntilTheyTuneIt() async {
        let model = bench.model()
        await model.load(from: bench.sources(trending: [listed(14, "Trending")]))
        #expect(!model.isShown)
        #expect(model.picks.isEmpty)
        #expect(model.leanings.isEmpty)

        await model.ask(for: .more, of: PicksHarness.crime)
        #expect(model.isShown)
    }

    @Test func ratingsAndDropsTeachTasteTooAndNewsStaysOutForThoseWhoDontWatchIt() async {
        bench.ratings.rows = [
            DataFixtures.showRating(show: 1, name: "The Wire", rating: 5), DataFixtures.showRating(show: 2, name: "Friends", rating: 0.5)
        ]
        bench.dropped.rows = [DataFixtures.dropped(show: 1), DataFixtures.dropped(show: 9)]
        bench.tmdb.configure { answers in
            answers.details = [
                1: TmdbFixtures.showDetail(id: 1, name: "The Wire", genres: [(80, "Crime")]),
                2: TmdbFixtures.showDetail(id: 2, name: "Friends", genres: [(35, "Comedy")])
            ]
        }
        let model = bench.model()
        let trending = [listed(81, "Tonight's News", genres: [10_763]), listed(82, "Trending", genres: [])]
        await model.load(from: bench.sources(trending: trending))

        #expect(model.picks.map(\.id) == [82])
        #expect(model.picks.first?.link == nil)
        #expect(model.influences.isEmpty, "a dropped show and a disliked one shape nothing")
        await model.ask(for: .more, of: PicksHarness.news)
        #expect(model.picks.first?.id == 81)
    }

    @Test func ratingOnlyASeasonTeachesTasteTooAndKeepsTheShowOutOfThePicks() async {
        bench.seasonRatings.ratings = [DataFixtures.seasonRating(show: 1, name: "The Wire", rating: 5)]
        bench.tmdb.configure { answers in
            answers.details = [1: TmdbFixtures.showDetail(id: 1, name: "The Wire", genres: [(80, "Crime")])]
            answers.recommended = [1: [listed(90, "From The Wire", genres: [80])]]
        }
        let model = bench.model()
        await model.load(from: bench.sources(trending: [listed(1, "The Wire", genres: [80])]))

        #expect(model.isShown)
        #expect(model.influences.map(\.id) == [1])
        #expect(model.picks.map(\.id) == [90])
    }

    @Test func anUnfamiliarLanguageAndMoreOfTheSameWaitTheirTurn() async {
        bench.watchCrime()
        let sameSeed = (90..<93).map { listed($0, "From The Wire") }
        bench.tmdb.configure { answers in
            answers.recommended = [1: sameSeed]
            answers.discovered = [listed(95, "Foreign", language: "tr"), listed(96, "English")]
        }
        let model = bench.model()
        await model.load(from: bench.sources())

        let order = model.picks.map(\.id)
        #expect(order.first == 90)
        #expect(order.last == 95)
        #expect(order.count == 5)
    }

    @Test func notInterestedTakesAPickAwayAtOnceUntilUndoneAndSaysWhenItCantSave() async throws {
        bench.watchCrime()
        bench.tmdb.configure { $0.recommended = [1: [listed(20, "Rogue One"), listed(21, "Ahsoka")]] }
        let shelf = bench.library()
        let model = bench.model(shelf)
        await model.load(from: bench.sources())

        await model.notInterested(model.picks[0])
        #expect(model.picks.map(\.id) == [21])
        #expect(bench.dismissed.upserted.map(\.showID) == [20])
        #expect(model.errorMessage == nil)
        #expect(shelf.undo.current?.message == "Won't Suggest Rogue One Again")
        await shelf.undo.perform()
        #expect(model.picks.map(\.id) == [20, 21])

        bench.dismissed.failure = TestError()
        await model.notInterested(model.picks[1])
        #expect(model.picks.map(\.id) == [20, 21])
        #expect(model.errorMessage != nil)
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func aPageThatGoesAwayWhileThePicksLoadStillFindsThemWhenItsBack() async {
        bench.watchCrime()
        bench.tmdb.configure { $0.recommended = [1: [listed(20, "Rogue One")]] }
        let model = bench.model()

        let page = Task { await model.load(from: bench.sources()) }
        page.cancel()
        await page.value

        #expect(model.phase == .loaded)
        #expect(model.picks.map(\.id) == [20])
    }

    @Test func searchHandsOverItsSourcesOnlyOnceEverythingIsIn() async {
        bench.tmdb.configure { answers in
            answers.genres = [PicksHarness.crime]
            answers.shows = [listed(1, "Trending")]
        }
        let search = SearchFixtures.model(tmdb: bench.tmdb)
        #expect(search.pickSources == nil)
        await search.loadTrending()
        await search.loadFacets()
        #expect(search.pickSources == nil)
        await search.loadCharts()
        #expect(search.pickSources?.trending.count == 1)
        #expect(search.pickSources?.genres == [PicksHarness.crime])
    }
}
