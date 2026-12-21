import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

/// A writer that explains every pick the same way, standing in for Apple Intelligence.
struct FakeReasonWriter: PickReasonWriter {
    func reason(for pick: String, about overview: String, genres: [String], because favorite: String) async -> String? {
        overview.isEmpty ? nil : "\(pick) for fans of \(favorite)"
    }
}

/// An interpreter answering as told.
struct FakeSearchInterpreter: SearchInterpreter {
    var answer: AskedSearch?

    func search(for words: String, genres: [TmdbGenre]) async -> AskedSearch? { answer }
}

@MainActor
struct PicksAndAskTests {
    private let tmdb = FakeTmdbService()
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let watchlist = FakeShowRowBackend<WatchlistItem>()
    private let watched = FakeWatchedBackend()
    private let dismissed = FakeShowRowBackend<ShowDismissed>()

    private var services: SearchServices {
        SearchServices(
            tmdb: tmdb, streaming: StreamingResolver(tmdb: tmdb, overrides: FakeStreamingOverrideBackend()),
            guide: FakeStreamingGuideBackend(), region: "US"
        )
    }

    private func library() -> UserLibrary {
        UserLibrary(userID: DataFixtures.userID, backends: LibraryBackends(
            watched: watched, ratings: ratings, watchlist: watchlist, started: FakeShowRowBackend<ShowStarted>(),
            dismissed: dismissed, dropped: FakeShowRowBackend<ShowDropped>(),
            rewatches: FakeRewatchBackend(), lists: FakeListsBackend(), follows: FakeFollowsBackend()
        ))
    }

    private func show(_ id: Int, _ name: String, genres: [Int] = [18]) -> TmdbShowSummary {
        SearchFixtures.show(id, name, genres: genres)
    }

    @Test func picksRankWhatSeveralFavoritesPointToAndLeaveOutTrackedShows() async {
        ratings.rows = [
            DataFixtures.showRating(show: 1, name: "Andor", rating: 5),
            DataFixtures.showRating(show: 2, name: "Severance", rating: 4.5),
            DataFixtures.showRating(show: 3, name: "Meh", rating: 2)
        ]
        watchlist.rows = [DataFixtures.watchlistItem(show: 13, name: "Saved")]
        tmdb.configure { answers in
            answers.recommended = [
                1: [show(10, "Shared"), show(11, "From Andor"), show(13, "Saved"), show(2, "Severance")],
                2: [show(12, "From Severance"), show(10, "Shared")]
            ]
            answers.details = [
                10: TmdbFixtures.showDetail(id: 10, name: "Shared", overview: "A rebellion."),
                11: TmdbFixtures.showDetail(id: 11, name: "From Andor")
            ]
        }
        let model = PicksModel(services: services, library: library(), writer: FakeReasonWriter())

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.picks.map(\.id) == [10, 12, 11])
        #expect(model.picks.first?.because.name == "Andor")
        #expect(model.picks.first?.reason != nil)
        #expect(model.picks.last?.reason == nil)
    }

    @Test func withoutRatingsPicksStartFromTheShowsWatchedMost() async {
        watched.summaries = [DataFixtures.showSummary(show: 1, name: "Andor", watched: 9), DataFixtures.showSummary(show: 2, watched: 1)]
        tmdb.configure { $0.recommended = [1: [show(20, "Rogue One")]] }
        let model = PicksModel(services: services, library: library(), writer: nil)

        await model.load()

        #expect(model.picks.map(\.id) == [20])
        #expect(model.picks.first?.reason == nil)
    }

    @Test func notInterestedTakesAPickAwayAtOnceUntilUndoneAndSaysWhenItCantSave() async {
        watched.summaries = [DataFixtures.showSummary(show: 1, name: "Andor", watched: 9)]
        tmdb.configure { $0.recommended = [1: [show(20, "Rogue One"), show(21, "Ahsoka")]] }
        let shelf = library()
        let model = PicksModel(services: services, library: shelf, writer: nil)
        await model.load()

        await model.notInterested(model.picks[0])
        #expect(model.picks.map(\.id) == [21])
        #expect(dismissed.upserted.map(\.showID) == [20])
        #expect(model.errorMessage == nil)
        #expect(shelf.undo.current?.message == "Won't Suggest Rogue One Again")
        await shelf.undo.perform()
        #expect(model.picks.map(\.id) == [20, 21])

        dismissed.failure = TestError()
        await model.notInterested(model.picks[1])
        #expect(model.picks.map(\.id) == [20, 21])
        #expect(model.errorMessage != nil)
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func plainWordsBecomeTMDBFiltersWithChipsSayingWhatWasUnderstood() async throws {
        tmdb.configure { answers in
            answers.genres = [SearchFixtures.genre(9648, "Mystery"), SearchFixtures.genre(18, "Drama")]
            answers.discovered = [show(30, "Broadchurch")]
        }
        let query = ShowQuery(genreIDs: [9648], originCountry: "GB", originalLanguage: "en", firstYear: 2010, lastYear: 2019,
                              longestEpisode: 45, endedOnly: true, minimumScore: 7.5)
        let model = AskModel(services: services, interpreter: FakeSearchInterpreter(answer: AskedSearch(query: query)))

        await model.ask("short British mysteries from the 2010s")

        guard case let .answered(words, understood, shows) = model.phase else {
            Issue.record("Expected an answer")
            return
        }
        #expect(words == "short British mysteries from the 2010s")
        #expect(shows.map(\.id) == [30])
        #expect(understood.first == "Mystery")
        #expect(understood.contains("2010–2019"))
        #expect(understood.contains("Ended"))
        #expect(understood.contains { $0.contains("45") })
        #expect(understood.count == 7)
        #expect(tmdb.queryCalls == [query])
    }

    @Test func aNamedShowBringsItsRecommendationsNarrowedByGenre() async throws {
        tmdb.configure { answers in
            answers.shows = [show(40, "Shōgun")]
            answers.recommended = [40: [show(41, "Funny", genres: [35]), show(42, "Epic", genres: [18, 10768])]]
        }
        let asked = AskedSearch(query: ShowQuery(genreIDs: [18]), like: "Shōgun")
        let model = AskModel(services: services, interpreter: FakeSearchInterpreter(answer: asked))

        await model.ask("something like Shōgun but serious")

        guard case let .answered(_, understood, shows) = model.phase else {
            Issue.record("Expected an answer")
            return
        }
        #expect(shows.map(\.id) == [42])
        #expect(understood.first == "Like Shōgun")
    }

    @Test func wordsThatCantBeUnderstoodSaySoAndOnlyQuestionsAreAsked() async {
        let model = AskModel(services: services, interpreter: FakeSearchInterpreter(answer: nil))

        await model.ask("asdf qwer zxcv")

        #expect(model.phase == .notUnderstood("asdf qwer zxcv"))
        #expect(AskModel.isQuestion("short british mysteries"))
        #expect(!AskModel.isQuestion("the bear"))
        #expect(AskModel.chips(for: AskedSearch(query: ShowQuery(firstYear: 2020)), genres: []) == ["Since 2020"])
        #expect(AskModel.chips(for: AskedSearch(query: ShowQuery(lastYear: 1999)), genres: []) == ["Before 2000"])
        #expect(AskModel.chips(for: AskedSearch(query: ShowQuery()), genres: []).isEmpty)
    }
}
