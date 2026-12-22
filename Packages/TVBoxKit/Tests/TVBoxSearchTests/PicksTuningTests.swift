import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

@MainActor
struct PicksTuningTests {
    private let bench = PicksHarness()

    @Test func aGenreTurnsUpThenDownThenBackAndTheTuningIsKept() async throws {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            let funny = listed(21, "Funny", genres: [35]), grim = listed(22, "Grim")
            answers.discover = { $0.genreIDs == [35] ? [funny] : [grim] }
        }
        let first = bench.model()
        await first.load(from: bench.sources())
        #expect(first.picks.map(\.id) == [22])

        await first.cycle(PicksHarness.comedy)
        #expect(first.tuning.level(of: 35) == .more)
        #expect(first.picks.map(\.id) == [21, 22])
        #expect(first.picks.first?.link == .askedGenre("Comedy"))
        #expect(first.leanings.first == "Comedy")
        #expect(!first.isRetuning)

        let second = bench.model()
        #expect(second.tuning.level(of: 35) == .more, "the next launch starts from it")
        #expect(second.isShown)

        await first.cycle(PicksHarness.comedy)
        #expect(first.tuning.level(of: 35) == .less)
        #expect(first.picks.map(\.id) == [22, 21])
        await first.cycle(PicksHarness.comedy)
        #expect(first.tuning.isUntouched)
        #expect(bench.model().tuning.isUntouched)
    }

    @Test func horrorCanBeAskedForThoughTMDBHasNoGenreForIt() async throws {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("horror", id: 1)]
            let scary = listed(31, "Scary", genres: [18]), grim = listed(22, "Grim")
            answers.discover = { $0.keywordGroups == [[1]] ? [scary] : [grim, scary] }
        }
        let model = bench.model()
        await model.load(from: bench.sources())
        let horror = try #require(model.genres.first { $0.name == "Horror" })
        let romance = try #require(model.genres.first { $0.name == "Romance" })

        await model.cycle(horror)
        #expect(model.picks.first?.id == 31)
        #expect(model.picks.first?.genres == ["Horror"])

        await model.cycle(horror)
        #expect(model.picks.map(\.id) == [22, 31])
        await model.cycle(romance)
        #expect(model.picks.map(\.id) == [22, 31], "a theme TMDB has no keyword for finds nothing new")
    }

    @Test func howNewDecidesWhichShowsCount() async {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            answers.recommended = [
                1: [
                    listed(41, "Ancient", began: "2009-01-01"), listed(42, "Undated", began: nil),
                    listed(43, "Recent", began: "2024-09-01")
                ]
            ]
        }
        let model = bench.model()
        await model.load(from: bench.sources(trending: [listed(44, "Back Again", began: "2015-01-01"), listed(45, "Brand New")]))
        #expect(Set(model.picks.map(\.id)) == [43, 44, 45])

        await model.setAge(.new)
        #expect(model.picks.map(\.id) == [45])
        await model.setAge(.any)
        #expect(Set(model.picks.map(\.id)) == [41, 42, 43, 44, 45])
        #expect(bench.tmdb.queryCalls.contains { $0.firstYear == nil })
    }

    @Test func keepingToAServiceLeavesOnlyWhatIsOnIt() async {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            answers.details[51] = TmdbFixtures.showDetail(id: 51, name: "On Apple", genres: [(80, "Crime")])
            answers.details[52] = TmdbFixtures.showDetail(id: 52, name: "Arriving", genres: [(80, "Crime")])
            let found = listed(53, "Also on Apple"), elsewhere = listed(54, "Elsewhere")
            answers.discover = { $0.providerIDs == [350] ? [found] : [elsewhere] }
        }
        let top = [ChartShow(tmdbID: 51, title: "On Apple")]
        let charts = [
            ServiceChart(service: "apple", name: "Apple TV", top: top, arriving: [ChartShow(tmdbID: 52, title: "Arriving")]),
            ServiceChart(service: "tubi", name: "Tubi", top: top)
        ]
        let model = bench.model()
        await model.load(from: bench.sources(charts: charts))
        #expect(model.picks.first?.heat == .chart(place: 1, service: "Apple TV"))
        #expect(model.picks.first { $0.id == 52 }?.heat == .arriving(service: "Apple TV"))

        await model.toggle(service: "Apple TV+")
        #expect(Set(model.picks.map(\.id)) == [51, 52, 53])
        await model.toggle(service: "Apple TV+")
        #expect(model.picks.contains { $0.id == 54 })
    }

    @Test func moreAndLessLikeAPickReshapeTheRestUntilUndone() async throws {
        bench.watchCrime()
        bench.tmdb.configure { answers in
            answers.discovered = [listed(61, "Liked"), listed(62, "Disliked"), listed(63, "Neutral", genres: [80])]
            answers.details[61] = TmdbFixtures.showDetail(id: 61, name: "Liked", genres: [(35, "Comedy")])
            answers.details[62] = TmdbFixtures.showDetail(id: 62, name: "Disliked", genres: [(80, "Crime")])
            answers.recommended = [61: [listed(64, "Kindred", genres: [35])]]
        }
        let library = bench.library()
        let model = bench.model(library)
        await model.load(from: bench.sources())

        await model.suggestMore(like: try #require(model.picks.first { $0.id == 61 }))
        #expect(library.undo.current?.message == "Suggesting More Like Liked")
        #expect(model.picks.first?.id == 64)
        #expect(model.picks.first?.link == .asked(ShowRef(id: 61, name: "Liked", posterPath: "/p.jpg")))
        #expect(!model.picks.contains { $0.id == 61 })

        await model.suggestLess(like: try #require(model.picks.first { $0.id == 62 }))
        #expect(!model.picks.contains { $0.id == 62 })
        #expect(model.tuning.lessLike.map(\.id) == [62])
        await library.undo.perform()
        #expect(model.picks.contains { $0.id == 62 })
        #expect(model.tuning.lessLike.isEmpty)

        await model.forget(try #require(model.tuning.moreLike.first))
        #expect(model.tuning.isUntouched)
        #expect(model.picks.contains { $0.id == 61 })
    }

    @Test func aShowThatShouldntCountStopsShapingThePicks() async throws {
        bench.watchCrime()
        bench.tmdb.configure { $0.recommended = [1: [listed(71, "From The Wire")], 2: [listed(72, "From Friends", genres: [35])]] }
        let model = bench.model()
        await model.load(from: bench.sources())
        let wire = try #require(model.influences.first)
        #expect(wire.name == "The Wire")
        #expect(model.counts(wire))

        await model.toggle(influence: wire)
        #expect(!model.counts(wire))
        #expect(model.influences.contains(wire), "it stays listed so it can be turned back on")
        #expect(model.picks.map(\.id) == [72])
        await model.reset()
        #expect(model.counts(wire))
        #expect(Set(model.picks.map(\.id)) == [71, 72])
    }

    @Test func aTuningChangedBeforeThePicksLoadWaitsForThem() async {
        bench.watchCrime()
        let model = bench.model()
        await model.setAge(.any)
        #expect(model.phase == .idle)
        #expect(bench.tmdb.queryCalls.isEmpty)

        await model.load(from: bench.sources())
        await model.load(from: bench.sources())
        #expect(model.phase == .loaded)
        #expect(model.tuning.age == .any)
    }
}
