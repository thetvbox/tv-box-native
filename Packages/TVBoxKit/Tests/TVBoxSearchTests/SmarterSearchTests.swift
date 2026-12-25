import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

/// Typos, descriptions, and requests nothing fits exactly.
@MainActor
struct SmarterSearchTests {
    private struct Guesser: SearchInterpreter {
        let answer: SearchGuess
        var person: String?
        func person(misspelledAs name: String) async -> String? { person }
        func guess(at words: String, genres: [TmdbGenre]) async -> SearchGuess { answer }
    }

    private let tmdb = FakeTmdbService()
    private let crime = TmdbGenre(id: 80, name: "Crime")
    private let comedy = TmdbGenre(id: 35, name: "Comedy")

    init() {
        tmdb.configure { $0.genres = [crime, comedy] }
    }

    private func search(_ words: String, _ guess: SearchGuess? = nil, person: String? = nil) async -> SearchModel {
        let guesser = guess.map { Guesser(answer: $0, person: person) }
        let model = SearchFixtures.model(tmdb: tmdb, interpreter: guesser)
        await model.search(words)
        return model
    }

    private func show(_ id: Int, _ name: String) -> TmdbShowSummary {
        SearchFixtures.show(id, name, genres: [80])
    }

    /// TMDB's title search, which wants every word spelled right but takes the start of one.
    private func titles(_ shows: [TmdbShowSummary]) {
        tmdb.configure { $0.search = { words in shows.filter { $0.name.localizedStandardContains(words) } } }
    }

    @Test(arguments: [("severence", "Severance"), ("stanger things", "Stranger Things"), ("game of throns", "Game of Thrones")])
    func aMisspeltTitleIsFoundAndSaysSo(typed: String, meant: String) async {
        titles([show(1, "Severance"), show(2, "Stranger Things"), show(3, "Game of Thrones"), show(4, "Seven Days")])

        let model = await search(typed)

        #expect(model.pool.map(\.name) == [meant])
        #expect(model.corrected == meant)
        #expect(model.understood == nil)
        await model.search("Severance")
        #expect(model.corrected == nil)
    }

    @Test func aTitleOneLetterOffIsStillATitleWhenTMDBFindsIt() async {
        let found = show(1, "Marvelous Mrs. Maisel")
        tmdb.configure { $0.search = { _ in [found] } }
        let model = await search("marvelous mrs maisels")
        #expect(model.understood == nil)
        #expect(model.pool.map(\.id) == [1])
    }

    @Test func aDescriptionIsAnsweredWithTheShowsItCouldMean() async throws {
        titles([show(1, "Breaking Bad"), show(2, "Weeds"), show(3, "Weeds and Seeds")])
        tmdb.configure { answers in
            answers.facts = [
                1: TmdbFixtures.facts(overview: "A chemist who used to teach turns to making drugs."),
                2: TmdbFixtures.facts(overview: "A mother in the suburbs sells drugs."),
                3: TmdbFixtures.facts(overview: "Gardening with friends.")
            ]
        }
        let guess = SearchGuess(shows: ["Weeds", "Breaking Bad", "Weeds and Seeds", "Chemistry Class", "Breaking Bad"])

        let model = await search("a chemistry teacher sells drugs", guess)

        let understood = try #require(model.understood)
        #expect(understood.guesses.map(\.name) == ["Breaking Bad", "Weeds"], "one that isn't real or tells another story is dropped")
        #expect(understood.usedIntelligence)
    }

    @Test func aGuessedPersonHasToBeSomeoneTheWordsName() async {
        let pedro = TmdbFixtures.person(1, "Pedro Pascal")
        tmdb.configure { answers in
            answers.people = [pedro, TmdbFixtures.person(2, "Tom Hanks")]
            answers.credits = [1: TmdbFixtures.credits(cast: [TmdbFixtures.credit(5, "The Last of Us", character: "Joel")])]
        }

        let model = await search("crime shows by that pascall guy qq", SearchGuess(people: ["Pedro Pascal", "Tom Hanks"]))

        #expect(model.understood?.people == [pedro])
        #expect(model.understood?.letGo.isEmpty == false || model.pool.isEmpty)
    }

    @Test func aNameMisspeltAllThroughIsWorkedOutByAppleIntelligence() async {
        let margot = TmdbFixtures.person(1, "Margot Robbie")
        tmdb.configure { answers in
            answers.people = [margot]
            answers.credits = [1: TmdbFixtures.credits(cast: [TmdbFixtures.credit(5, "Pan Am", character: "Laura")])]
        }

        let model = await search("shows with margo robi", SearchGuess(), person: "Margot Robbie")

        #expect(model.understood?.terms == [.person(margot)])
        #expect(model.understood?.usedIntelligence == true)
        #expect(model.pool.map(\.name) == ["Pan Am"])
        #expect(await search("shows with margo robi", SearchGuess(), person: "Tom Hanks").understood?.people.isEmpty != false)
    }

    @Test func aStoryIsAnsweredWithWhatSharesTheMostOfIt() async {
        let (nearest, farther, unrelated) = (show(1, "Nearest"), show(2, "Farther"), show(3, "Unrelated"))
        tmdb.configure { answers in
            answers.keywords = [
                TmdbKeyword("time travel", id: 1), TmdbKeyword("kennedy assassination", id: 2), TmdbKeyword("teacher", id: 3),
                TmdbKeyword("moustache", id: 4)
            ]
            answers.search = { _ in [] }
            answers.discover = { query in
                switch query.keywordGroups {
                case [[1]]: [farther, nearest]
                case [[2]]: [nearest]
                case [[3]]: [unrelated]
                default: []
                }
            }
        }

        let model = await search("a teacher with a moustache and time travel to stop the kennedy assassination")

        #expect(model.pool.map(\.name) == ["Nearest", "Farther"], "one everyday word in common isn't enough")
        #expect(model.understood?.isNearest == true)
        #expect(model.understood?.usedTerms == [.theme("time travel"), .theme("kennedy assassination")])
    }

    @Test func aDescriptionInPiecesIsReadByTheWordsTMDBKnows() async {
        let found = show(9, "Found")
        tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("small town", id: 1), TmdbKeyword("sheriff", id: 2)]
            answers.search = { _ in [] }
            answers.discovered = [found]
        }

        let model = await search("small town sheriff zzz")

        #expect(model.understood?.terms == [.theme("small town"), .theme("sheriff")])
        #expect(model.understood?.unplaced == ["zzz"])
    }

    @Test func severalThemesFindShowsTaggedWithAnyKindOfEach() async {
        let both = show(1, "Both"), one = show(2, "One")
        tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("vampire", id: 1), TmdbKeyword("teenager", id: 2)]
            answers.discover = { query in
                switch query.keywordGroups {
                case [[1]]: [both, one]
                case [[2]]: [both]
                default: []
                }
            }
        }
        #expect(await search("teen vampire shows").pool.map(\.id) == [1])
    }

    @Test func whenNothingFitsTheLeastTellingThingIsLetGo() async {
        let found = show(1, "Close")
        tmdb.configure { answers in answers.discover = { $0.firstYear == nil && $0.minimumScore == nil ? [found] : [] } }

        let model = await search("best crime from the 90s")
        #expect(model.pool.map(\.id) == [1])
        #expect(model.understood?.letGo == [.rated(8), .years(from: 1_990, to: 1_999)])

        await model.remove(.years(from: 1_990, to: 1_999))
        #expect(model.understood?.letGo == [.rated(8)])

        tmdb.configure { $0.discover = { _ in [] } }
        #expect(await search("best crime comedy").understood?.letGo.isEmpty == true)
    }

    @Test func anOccasionSaysNothingAboutTheShow() async {
        tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("horror", id: 1), TmdbKeyword("gore", id: 2), TmdbKeyword("heartwarming", id: 3)]
            answers.discovered = [show(1, "Found")]
        }
        #expect(await search("something scary but not too gory for date night").understood?.terms == [
            .theme("horror"), .without(.theme("gore"))
        ])
        #expect(await search("anything light to watch while cooking").understood?.terms == [.theme("feel good")])
        #expect(tmdb.queryCalls.last?.keywordGroups == [[3]], "a mood is looked up by the names TMDB gives it")
    }

    @Test func aStoryNothingComesNearFindsNothingRatherThanNoise() async {
        tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("wealthy", id: 1), TmdbKeyword("media", id: 2), TmdbKeyword("company", id: 3)]
            answers.search = { _ in [] }
            answers.discovered = []
        }
        let model = await search("wealthy media company feud")
        #expect(model.understood == nil)
        #expect(model.pool.isEmpty)
    }

    @Test func describedShowsStandAloneWhenTheRestOnlyComesClose() async throws {
        titles([show(1, "Peaky Blinders")])
        let close = show(2, "Close")
        tmdb.configure { answers in
            answers.keywords = [TmdbKeyword("razor", id: 1)]
            answers.facts = [1: TmdbFixtures.facts(overview: "A gangster family of 1919 with razor blades in their caps.")]
            answers.discover = { $0.minimumScore == nil ? [close] : [] }
        }
        let model = await search("best crime gangster razor blades caps", SearchGuess(shows: ["Peaky Blinders"]))
        let understood = try #require(model.understood)
        #expect(understood.guesses.map(\.name) == ["Peaky Blinders"])
        #expect(understood.shows.isEmpty && understood.terms.isEmpty)
    }

    @Test func aCorrectedNameStillAFewLettersOffFindsThePerson() async {
        let bryan = TmdbFixtures.person(3, "Bryan Cranston")
        tmdb.configure { answers in
            answers.people = [bryan]
            answers.credits = [3: TmdbFixtures.credits(cast: [TmdbFixtures.credit(5, "Breaking Bad", character: "Walter White")])]
        }
        let model = await search("shows with brian cranstn", SearchGuess(), person: "Brian Cranston")
        #expect(model.understood?.people == [bryan])
    }

    @Test func guessedGenresCountOnlyWhenTheWordsGaveNoneThemselves() async {
        tmdb.configure { answers in
            answers.search = { _ in [] }
            answers.discovered = [show(1, "Found")]
        }
        #expect(await search("shows to unwind with", SearchGuess(terms: [.genre(comedy)])).understood?.terms == [.genre(comedy)])
        #expect(await search("crime shows to unwind with", SearchGuess(terms: [.genre(comedy)])).understood?.terms == [.genre(crime)])
        #expect(await search("90s crime").understood?.terms == [.genre(crime), .years(from: 1_990, to: 1_999)])
    }

    @Test func showsPlentyHaveRatedComeBeforeTheRest() async {
        let (known, daily) = (show(1, "Known"), show(2, "Daily"))
        tmdb.configure { answers in
            answers.discover = { $0.fewestVotes > ShowQuery.usualVotes ? [known] : [daily, known] }
        }
        #expect(await search("crime shows").pool.map(\.name) == ["Known", "Daily"])
    }
}
