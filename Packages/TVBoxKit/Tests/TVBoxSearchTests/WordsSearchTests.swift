import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

/// An interpreter answering as told, in place of Apple Intelligence.
private struct FakeInterpreter: SearchInterpreter {
    var answer: [SearchTerm] = []
    var people: [String] = []
    var shows: [String] = []
    var gate: AsyncGate?

    func person(misspelledAs name: String) async -> String? { nil }

    func guess(at words: String, genres: [TmdbGenre]) async -> SearchGuess {
        await gate?.wait()
        return SearchGuess(terms: answer, people: people, shows: shows)
    }
}

@MainActor
struct WordsSearchTests {
    private let tmdb = FakeTmdbService()
    private let crime = TmdbGenre(id: 80, name: "Crime")
    private let comedy = TmdbGenre(id: 35, name: "Comedy")

    private func model(_ interpreter: (any SearchInterpreter)? = nil) -> SearchModel {
        SearchFixtures.model(tmdb: tmdb, interpreter: interpreter)
    }

    private func show(_ id: Int, _ name: String, genres: [Int] = [80]) -> TmdbShowSummary {
        SearchFixtures.show(id, name, genres: genres)
    }

    private func configure(titles: [TmdbShowSummary] = [], found: [TmdbShowSummary] = []) {
        tmdb.configure { answers in
            answers.genres = [crime, comedy]
            answers.providerList = [SearchFixtures.provider(8, "Netflix", priority: 1)]
            answers.keywords = [
                TmdbKeyword("folk horror", id: 2), TmdbKeyword("horror", id: 1), TmdbKeyword("vampire", id: 3)
            ]
            answers.shows = titles
            answers.discovered = found
        }
    }

    @Test func horrorMoviesFindsHorrorShowsWithNoHelp() async throws {
        configure(found: [show(30, "Midnight Mass")])
        let model = model()

        await model.search("horror movies")

        let understood = try #require(model.understood)
        #expect(understood.terms == [.theme("horror")])
        #expect(understood.asksForFilms)
        #expect(!understood.usedIntelligence)
        #expect(model.pool.map(\.id) == [30])
        #expect(model.titleMatches.isEmpty)
        #expect(tmdb.queryCalls.first?.keywordGroups == [[1, 2]], "the exact keyword leads, and its kinds count too")
    }

    @Test func aShowNamedByTheWordsLeadsWhatTheyAskFor() async {
        configure(titles: [show(1, "American Crime"), show(2, "Unrelated")], found: [show(30, "The Wire")])
        let model = model()

        await model.search("crime")

        #expect(model.titleMatches.map(\.id) == [1])
        #expect(model.pool.map(\.id) == [30])
        await model.search("")
        #expect(model.understood == nil)
        #expect(model.titleMatches.isEmpty)
    }

    @Test func everyKindOfTermReachesTMDB() async throws {
        configure(found: [show(30, "Found")])
        let model = model(FakeInterpreter())

        await model.search("best finished british korean crime miniseries under 30 minutes on netflix since 2025 not scary no comedy")

        let query = try #require(tmdb.queryCalls.first)
        #expect(query.genreIDs == [80])
        #expect(query.excludedGenreIDs == [35, 10_763, 10_767], "nightly talk and news stay out unless they're asked for")
        #expect(query.excludedKeywordIDs == [1, 2])
        #expect(query.providerIDs == [8])
        #expect(query.region == "US")
        #expect(query.originCountry == "GB")
        #expect(query.originalLanguage == "ko")
        #expect(query.firstYear == 2_025)
        #expect(query.longestEpisode == 30)
        #expect(query.miniseriesOnly)
        #expect(query.endedOnly)
        #expect(query.minimumScore == 8)
    }

    @Test func newShowsNeedFewerVotesSinceNobodyHasHadLong() async {
        configure(found: [show(30, "Found")])
        let model = model()

        await model.search("new crime shows")

        #expect(tmdb.queryCalls.first?.fewestVotes == ShowQuery.votesWhenNew)
    }

    @Test func wordsOutsideTheVocabularyAreTriedAsKeywords() async throws {
        configure(found: [show(30, "Interview with the Vampire")])
        let model = model()

        await model.search("crime shows about glorbs and vampires")
        #expect(model.understood?.terms == [.genre(crime), .theme("vampire")])
        #expect(model.understood?.unplaced == ["glorbs"])

        tmdb.configure { $0.keywords.append(TmdbKeyword("glorb", id: 5)) }
        await model.search("crime shows about glorbs")
        #expect(model.understood?.terms == [.genre(crime), .theme("glorbs")])
        #expect(model.understood?.unplaced == [])
    }

    @Test func aSearchWithNoTitleAtAllIsTriedAsAKeyword() async {
        configure(found: [show(30, "Found")])
        tmdb.configure { $0.keywords = [TmdbKeyword("submarine", id: 9)] }
        let model = model()

        await model.search("submarines")

        #expect(model.understood?.terms == [.theme("submarines")])
        #expect(tmdb.queryCalls.first?.keywordGroups == [[9]])
    }

    @Test func goodShowsToWatchGetsWhatsPopular() async {
        configure(found: [show(30, "Popular")])
        let model = model()

        await model.search("good shows to watch")

        #expect(model.understood?.terms.isEmpty == true)
        #expect(model.pool.map(\.id) == [30])
    }

    @Test func aTitleHoldingTheWholeSearchStopsAnyGuessing() async {
        configure(titles: [show(1, "Something in the Rain")], found: [show(30, "Found")])
        let model = model(FakeInterpreter(answer: [.genre(crime)]))

        await model.search("something in the rain")

        #expect(model.understood == nil)
        #expect(model.pool.map(\.id) == [1])
        #expect(tmdb.queryCalls.isEmpty)
    }

    @Test func appleIntelligenceFinishesWhatTheVocabularyCant() async throws {
        configure(found: [show(30, "Found")])
        let gate = AsyncGate()
        let guesses: [SearchTerm] = [.theme("horror"), .theme("unheard of"), .like("Made Up Show")]
        let model = model(FakeInterpreter(answer: guesses, gate: gate))

        let search = Task { await model.search("crime shows to keep me up at night") }
        await gate.arrival()
        #expect(model.isThinking)
        await gate.open()
        await search.value

        let understood = try #require(model.understood)
        #expect(understood.terms == [.genre(crime), .theme("horror")], "a theme TMDB lacks and a show never named are dropped")
        #expect(understood.usedIntelligence)
        #expect(understood.unplaced.isEmpty)
        #expect(!model.isThinking)
    }

    @Test func aGuessThatFindsNothingLeavesWhatWasFound() async {
        configure(found: [])
        tmdb.configure { answers in
            let found = show(30, "Found")
            answers.discover = { $0.keywordGroups.isEmpty ? [found] : [] }
        }
        let model = model(FakeInterpreter(answer: [.theme("horror")]))

        await model.search("crime shows to keep me up")

        #expect(model.understood?.usedIntelligence == false)
        #expect(model.pool.map(\.id) == [30])
        #expect(model.understood?.unplaced == ["keep"])
    }

    @Test func aRequestNobodyUnderstandsIsJustATitleSearch() async {
        configure()
        let model = model(FakeInterpreter())

        await model.search("asdf qwer")

        #expect(model.understood == nil)
        #expect(model.resultsPhase == .loaded)
        #expect(!model.isThinking)
    }

    @Test func typingOnWhileItsThinkingDropsTheAnswer() async {
        configure(found: [show(30, "Found")])
        let gate = AsyncGate()
        let model = model(FakeInterpreter(answer: [.theme("horror")], gate: gate))

        let first = Task { await model.search("crime shows to keep me up") }
        await gate.arrival()
        await model.search("crime")
        await gate.open()
        await first.value

        #expect(model.understood?.terms == [.genre(crime)])
        #expect(model.understood?.usedIntelligence == false)
        #expect(!model.isThinking)
    }

    @Test func aNamedShowBringsItsRecommendationsThatFitThenMoreOfItsKind() async {
        configure(titles: [show(40, "Shōgun", genres: [80, 35])], found: [show(40, "Shōgun"), show(43, "More"), show(41, "Funny")])
        tmdb.configure { $0.recommended = [40: [show(41, "Funny", genres: [35]), show(42, "Serious", genres: [80])]] }
        let model = model()

        await model.search("shows like shogun but funny")
        #expect(model.pool.map(\.id) == [41, 43], "a recommendation that isn't funny is left out")

        tmdb.configure { $0.facts = [41: TmdbFixtures.facts(streamingOn: 8), 42: TmdbFixtures.facts()] }
        await model.search("shows like shogun on netflix")
        #expect(model.pool.map(\.id) == [41, 43], "where it streams is TMDB's to say, with what's recommended first")
        #expect(tmdb.queryCalls.last?.genreIDs == [80, 35])

        tmdb.configure { $0.recommended = [40: (50..<60).map { show($0, "Similar") }] }
        await model.search("shows like shogun")
        #expect(model.pool.count == 10, "enough by themselves")

        tmdb.configure { $0.shows = [] }
        await model.search("")
        await model.search("shows like shogun")
        #expect(model.understood?.shows.isEmpty == true)
    }

    @Test func aSummaryIsCheckedAgainstEverythingItSays() {
        let show = TmdbFixtures.decode(TmdbShowSummary.self, [
            "id": 1, "name": "Dark", "first_air_date": "2017-12-01", "vote_average": 8.4, "genre_ids": [80],
            "origin_country": ["DE"], "original_language": "de"
        ])
        let undated = SearchFixtures.show(2, "Undated", genres: nil)
        #expect(ShowQuery { $0.originCountry = "DE" }.allows(show))
        #expect(!ShowQuery { $0.originCountry = "GB" }.allows(show))
        #expect(!ShowQuery { $0.originCountry = "GB" }.allows(undated))
        #expect(!ShowQuery { $0.originalLanguage = "en" }.allows(show))
        #expect(!ShowQuery { $0.minimumScore = 9 }.allows(show))
        #expect(!ShowQuery { $0.excludedGenreIDs = [80] }.allows(show))
        #expect(!ShowQuery { $0.genreIDs = [35] }.allows(undated))
        #expect(ShowQuery { $0.firstYear = 2_015 }.allows(show))
        #expect(!ShowQuery { $0.lastYear = 2_015 }.allows(show))
        let dateless = TmdbFixtures.decode(TmdbShowSummary.self, ["id": 3, "name": "Someday", "vote_average": 0])
        #expect(!ShowQuery { $0.firstYear = 2_015 }.allows(dateless))
    }

    @Test func takingAChipOffWidensTheSearchUntilOnlyTitlesAreLeft() async {
        configure(titles: [show(1, "Crime Horror Show")], found: [show(30, "Found")])
        let model = model()
        await model.search("crime horror")
        #expect(model.titleMatches.map(\.id) == [1])

        await model.remove(.theme("horror"))
        #expect(model.understood?.terms == [.genre(crime)])
        #expect(tmdb.queryCalls.last?.keywordGroups == [])

        await model.remove(.genre(crime))
        #expect(model.understood == nil)
        #expect(model.titleMatches.isEmpty)
        #expect(model.pool.map(\.id) == [1])
        await model.remove(.genre(crime))
        #expect(model.understood == nil)
    }

    @Test func aChipTakenOffWhenTMDBCantAnswerSaysSo() async {
        configure(found: [show(30, "Found")])
        let model = model()
        await model.search("crime comedy")

        tmdb.configure { $0.thrown = CancellationError() }
        await model.remove(.genre(comedy))
        #expect(model.resultsPhase == .loaded)

        tmdb.configure { $0.thrown = nil; $0.failure = .notFound }
        await model.search("crime")
        await model.remove(.genre(comedy))
        #expect(model.resultsPhase == .failed)
        #expect(model.errorMessage != nil)
    }

    @Test func aThemeOrServiceTMDBDoesntHaveFindsNothingRatherThanEverything() async throws {
        configure(found: [show(30, "Found")])
        let finder = WordsFinder(tmdb: tmdb, providers: [], region: "US", year: 2_026)

        #expect(try await finder.shows(for: [.theme("nonsense")]).shows.isEmpty)
        #expect(try await finder.shows(for: [.service("Netflix")]).shows.isEmpty)
        #expect(try await finder.shows(for: [.without(.ended)]).shows.count == 1)
    }
}
