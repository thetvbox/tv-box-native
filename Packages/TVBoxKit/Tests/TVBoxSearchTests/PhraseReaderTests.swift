import Testing
import TVBoxData
@testable import TVBoxSearch

struct PhraseReaderTests {
    private static let comedy = TmdbGenre(id: 35, name: "Comedy")
    private static let crime = TmdbGenre(id: 80, name: "Crime")
    private static let mystery = TmdbGenre(id: 9_648, name: "Mystery")
    private static let drama = TmdbGenre(id: 18, name: "Drama")
    private static let animation = TmdbGenre(id: 16, name: "Animation")

    private let reader = PhraseReader(
        genres: [comedy, crime, mystery, drama, animation],
        services: ["Netflix", "Apple TV+", "Amazon Prime Video", "Max", "Disney Plus"],
        year: 2_026
    )

    /// A search and everything it should be taken to ask for.
    struct Request: Sendable, CustomTestStringConvertible {
        let words: String
        let terms: [SearchTerm]
        var testDescription: String { words }

        init(_ words: String, _ terms: [SearchTerm]) {
            self.words = words
            self.terms = terms
        }
    }

    private static let subjects: [Request] = [
        Request("horror movies", [.theme("horror")]),
        Request("Horror", [.theme("horror")]),
        Request("short British mysteries", [.episodesUnder(45), .country("GB"), .genre(mystery)]),
        Request("new horror shows", [.years(from: 2_025, to: nil), .theme("horror")]),
        Request("funny crime shows on Netflix", [.genre(comedy), .genre(crime), .service("Netflix")]),
        Request("K-dramas", [.genre(drama), .language("ko")]),
        Request("anime series", [.genre(animation), .language("ja")]),
        Request("rom-coms from the 90s", [.genre(comedy), .theme("romance"), .years(from: 1_990, to: 1_999)]),
        Request("best thrillers since 2020", [.rated(8), .theme("thriller"), .years(from: 2_020, to: nil)])
    ]

    private static let details: [Request] = [
        Request("crime before 2000", [.genre(crime), .years(from: nil, to: 1_999)]),
        Request("crime shows from 2010 to 2015", [.genre(crime), .years(from: 2_010, to: 2_015)]),
        Request("old comedies from the 2010s", [.genre(comedy), .years(from: 2_010, to: 2_019)]),
        Request("nineties sitcoms", [.genre(comedy), .theme("sitcom"), .years(from: 1_990, to: 1_999)]),
        Request("comedies under 30 minutes", [.genre(comedy), .episodesUnder(30)]),
        Request("half hour comedies", [.episodesUnder(30), .genre(comedy)]),
        Request("finished mystery miniseries", [.ended, .genre(mystery), .miniseries]),
        Request("crime this year", [.genre(crime), .years(from: 2_026, to: 2_026)]),
        Request("crime from last year", [.genre(crime), .years(from: 2_025, to: 2_025)]),
        Request("classic comedy", [.years(from: nil, to: 1_999), .genre(comedy)])
    ]

    @Test(arguments: subjects + details)
    func everydayRequestsAreUnderstoodWholeOnEveryDevice(_ request: Request) {
        let reading = reader.read(request.words)

        #expect(reading.terms == request.terms)
        #expect(reading.isComplete, "nothing was left over: \(reading.leftovers)")
    }

    @Test(arguments: ["The Bear", "New Girl", "1923", "Lost", "House of the Dragon", "best medicine", "new"])
    func titlesArentTakenForRequests(title: String) {
        let reading = reader.read(title)

        #expect(!reading.isComplete)
        #expect(!reading.mayMeanMore)
    }

    @Test func servicesAreKnownByAnyNameAndEverydayWordsOnlyAfterOn() {
        #expect(reader.read("crime on apple").terms.contains(.service("Apple TV+")))
        #expect(reader.read("prime video crime").terms.contains(.service("Amazon Prime Video")))
        #expect(reader.read("hbo max crime").terms.contains(.service("Max")))
        #expect(reader.read("crime on disney+").terms.contains(.service("Disney Plus")))
        #expect(reader.read("mad max").terms.isEmpty)
        #expect(reader.read("crime on hulu").leftovers == ["hulu"], "a service the region doesn't have")
    }

    @Test func whatIsSaidNotToWantIsLeftOut() {
        let reading = reader.read("crime but not scary and no comedies")

        #expect(reading.terms == [.genre(Self.crime), .without(.theme("horror")), .without(.genre(Self.comedy))])
        #expect(reading.isComplete)
        #expect(reader.read("comedy without comedy").terms == [.without(.genre(Self.comedy))])
        #expect(reader.read("crime not new").terms == [.genre(Self.crime)], "only genres and themes can stay out")
    }

    @Test func aShowAfterLikeIsTheModelAndTheRestStillCounts() {
        #expect(reader.read("something like Shōgun but funny").terms == [.like("Shōgun"), .genre(Self.comedy)])
        #expect(reader.read("shows similar to Law & Order on Netflix").terms == [.like("Law & Order"), .service("Netflix")])
        #expect(reader.read("I like").terms.isEmpty)
    }

    @Test func slipsAndHalfTypedWordsAreForgivenOnceItReadsLikeARequest() {
        #expect(reader.read("horor movies").terms == [.theme("horror")])
        #expect(reader.read("horror moveis").isComplete)
        #expect(reader.read("horror moveis").asksForFilms)
        #expect(reader.read("horror mov").isComplete)
        #expect(!reader.read("horor").isComplete, "one odd word alone may be a title")
        #expect(reader.read("horror xq").leftovers == ["xq"])
    }

    @Test func wordsNobodyKnowsAreKeptInRunsForAnotherLook() {
        let reading = reader.read("crime shows about cold cases in small towns")

        #expect(reading.leftovers == ["cold cases", "small towns"])
        #expect(reading.mayMeanMore)
        #expect(reading.isAsking)
        #expect(!reading.asksForFilms)
        #expect(reader.read("crime films").asksForFilms)
        #expect(reader.read("comedies 45s").leftovers == ["45s"])
        #expect(reader.read("western").leftovers == ["western"], "a genre TMDB doesn't list isn't one")
    }

    @Test func oneSlipIsALetterAddedDroppedChangedOrSwapped() {
        #expect("comdy".isOneSlip(from: "comedy"))
        #expect("comeedy".isOneSlip(from: "comedy"))
        #expect("comady".isOneSlip(from: "comedy"))
        #expect("moveis".isOneSlip(from: "movies"))
        #expect(!"comedy".isOneSlip(from: "comedy"))
        #expect(!"comb".isOneSlip(from: "comedy"))
        #expect(!"cumidy".isOneSlip(from: "comedy"))
    }

    @Test func chipsSayWhatWasUnderstood() {
        #expect(SearchTerm.like("Andor").title == "Like Andor")
        #expect(SearchTerm.genre(Self.crime).title == "Crime")
        #expect(SearchTerm.theme("time travel").title == "Time Travel")
        #expect(SearchTerm.service("Apple TV+").title == "On Apple TV")
        #expect(SearchTerm.country("GB").title.hasPrefix("From "))
        #expect(SearchTerm.language("ko").title.hasPrefix("In "))
        #expect(SearchTerm.years(from: 2_010, to: 2_019).title == "2010–2019")
        #expect(SearchTerm.years(from: 2_024, to: 2_024).title == "2024")
        #expect(SearchTerm.years(from: 2_020, to: nil).title == "Since 2020")
        #expect(SearchTerm.years(from: nil, to: 1_999).title == "Before 2000")
        #expect(SearchTerm.years(from: nil, to: nil).title == "Any Year")
        #expect(SearchTerm.episodesUnder(45).title == "Episodes under 45 min")
        #expect(SearchTerm.miniseries.title == "Miniseries")
        #expect(SearchTerm.ended.title == "Finished")
        #expect(SearchTerm.rated(8).title.hasPrefix("Rated 8"))
        #expect(SearchTerm.without(.theme("horror")).title == "No Horror")
        #expect(SearchTerm.ended.id == .ended)
    }

    @Test func guessesNeverReplaceWhatWasReadForCertain() {
        let certain: [SearchTerm] = [.country("GB"), .without(.theme("horror"))]
        let guesses: [SearchTerm] = [
            .country("US"), .theme("horror"), .language("en"), .language("fr"), .theme("cold case"), .theme("cold case")
        ]

        #expect(certain.adding(guesses) == certain + [.language("en"), .theme("cold case")])
        #expect(([] as [SearchTerm]).adding([.like("A"), .years(from: 1_990, to: nil), .episodesUnder(30), .rated(8)]).count == 4)
    }

    @Test func theSuggestedSearchesNeedNoAppleIntelligence() {
        for example in ["New horror shows", "Short British mysteries", "Something like The Bear"] {
            #expect(reader.read(example).isComplete)
        }
    }
}
