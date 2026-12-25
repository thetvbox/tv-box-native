import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxSearch

/// Searches that name someone, as in "margot robbie shows".
@MainActor
struct PeopleSearchTests {
    private let tmdb = FakeTmdbService()
    private let margot = TmdbFixtures.person(1, "Margot Robbie")
    private let christina = TmdbFixtures.person(2, "Christina Ricci")
    private let short = TmdbFixtures.person(3, "Martin Short")
    private let simmons = TmdbFixtures.person(4, "J.K. Simmons")
    private let phoebe = TmdbFixtures.person(5, "Phoebe Waller-Bridge", department: "Writing")
    private let local = TmdbFixtures.person(6, "Asha Rao", votes: 3)
    private let comedy = TmdbGenre(id: 35, name: "Comedy")

    init() {
        tmdb.configure { answers in
            answers.people = [margot, christina, short, simmons, phoebe, local]
            answers.genres = [comedy, TmdbGenre(id: 18, name: "Drama")]
            answers.providerList = [SearchFixtures.provider(8, "Netflix", priority: 1)]
            answers.keywords = [TmdbKeyword("airline", id: 7)]
            answers.credits = [
                1: TmdbFixtures.credits(
                    cast: [
                        TmdbFixtures.credit(10, "Pan Am", character: "Laura Cameron", episodes: 14, votes: 200),
                        TmdbFixtures.credit(11, "Neighbours", character: "Donna Freedman", episodes: 311, votes: 300, genres: [18, 35]),
                        TmdbFixtures.credit(12, "Late Night", character: "Self - Guest", episodes: 3, votes: 900, genres: [10_767])
                    ],
                    crew: [
                        TmdbFixtures.credit(13, "Maid", job: "Executive Producer", votes: 200),
                        TmdbFixtures.credit(14, "Set Visit", job: "Thanks")
                    ]
                ),
                2: TmdbFixtures.credits(cast: [TmdbFixtures.credit(10, "Pan Am", character: "Maggie Ryan")]),
                3: TmdbFixtures.credits(cast: [TmdbFixtures.credit(20, "Only Murders", character: "Oliver Putnam")]),
                4: TmdbFixtures.credits(cast: [TmdbFixtures.credit(21, "Counterpart", character: "Howard Silk")]),
                5: TmdbFixtures.credits(crew: [
                    TmdbFixtures.credit(22, "Fleabag", job: "Writer"), TmdbFixtures.credit(22, "Fleabag", job: "Creator"),
                    TmdbFixtures.credit(23, "Crashing", job: "Creator")
                ]),
                6: TmdbFixtures.credits(cast: [TmdbFixtures.credit(24, "Village Days", character: "Meera")])
            ]
            answers.search = { _ in [] }
        }
    }

    private func search(_ words: String, _ interpreter: (any SearchInterpreter)? = nil) async -> SearchModel {
        let model = SearchFixtures.model(tmdb: tmdb, interpreter: interpreter)
        await model.search(words)
        return model
    }

    @Test(arguments: [
        "margot robbie shows", "Margot Robbie", "shows with margot robbie", "margot robbie's shows", "something starring Margot Robbie",
        "what shows was margot robbie in", "margo robbie shows", "margot robie"
    ])
    func anActorsNameFindsTheirShows(words: String) async throws {
        let model = await search(words)

        let understood = try #require(model.understood)
        #expect(understood.terms == [.person(margot)])
        #expect(understood.people == [margot])
        #expect(model.pool.map(\.name) == ["Neighbours", "Pan Am", "Maid"], "parts first, then work behind the camera; no guest spots")
        #expect(understood.roles[11]?.title == "as Donna Freedman")
        #expect(understood.roles[13]?.title == "Executive Producer")
        #expect(understood.unplaced.isEmpty)
        #expect(!understood.usedIntelligence)
    }

    @Test func aNameNarrowsWithEverythingElseAsked() async throws {
        let funny = await search("funny shows with margot robbie")
        #expect(funny.understood?.terms == [.genre(comedy), .person(margot)])
        #expect(funny.pool.map(\.name) == ["Neighbours"])

        let both = await search("margot robbie and christina ricci")
        #expect(both.pool.map(\.name) == ["Pan Am"])

        tmdb.configure { $0.facts = [10: TmdbFixtures.facts(keywords: [7]), 11: TmdbFixtures.facts(streamingOn: 8)] }
        #expect(await search("margot robbie on netflix").pool.map(\.name) == ["Neighbours"])
        #expect(await search("margot robbie airline shows").pool.map(\.name) == ["Pan Am"])
    }

    @Test func wordsInsideANameArentReadAsAnythingElse() async {
        #expect(await search("martin short shows").understood?.terms == [.person(short)])
        #expect(await search("JK Simmons").understood?.terms == [.person(simmons)])
        #expect(await search("short comedies").understood?.terms == [.episodesUnder(45), .genre(comedy)])
    }

    @Test func aLesserKnownNameCountsOnlyWhenItIsntATheme() async {
        #expect(await search("asha rao").understood?.terms == [.person(local)])

        tmdb.configure { $0.keywords = [TmdbKeyword("asha rao", id: 9)] }
        #expect(await search("shows about asha rao").understood?.terms == [.theme("asha rao")])
    }

    @Test func aShowsMakersBringWhatTheyMade() async {
        let fleabag = SearchFixtures.show(22, "Fleabag", genres: [35])
        let creator = TmdbPerson(id: 5, name: "Phoebe Waller-Bridge")
        tmdb.configure { answers in
            answers.search = { $0 == "Fleabag" ? [fleabag] : [] }
            answers.facts = [22: TmdbFixtures.facts(creators: [creator])]
        }

        let model = await search("shows from the creator of Fleabag")
        #expect(model.understood?.people.map(\.name) == ["Phoebe Waller-Bridge"])
        #expect(model.pool.map(\.name) == ["Crashing", "Fleabag"])
        #expect(model.understood?.roles[22]?.title == "Creator")

        #expect(await search("from the creator of Nothing").understood == nil)
    }

    @Test func aLastNameAloneIsEnoughWhenItMeansNothingElse() async {
        let director = TmdbFixtures.person(8, "Quentin Tarantino", department: "Directing")
        tmdb.configure { answers in
            answers.people = [director]
            answers.credits = [8: TmdbFixtures.credits(crew: [TmdbFixtures.credit(80, "Justified", job: "Executive Producer")])]
        }
        #expect(await search("tarantino shows").understood?.people == [director])
        tmdb.configure { $0.keywords = [TmdbKeyword("tarantino", id: 7)] }
        #expect(await search("tarantino shows").understood?.people == [])
    }

    @Test func aTitleByThatExactNameWinsOverThePerson() async {
        let show = SearchFixtures.show(30, "Margot Robbie", genres: [99])
        tmdb.configure { $0.search = { _ in [show] } }

        let model = await search("margot robbie")

        #expect(model.understood == nil)
        #expect(model.pool.map(\.id) == [30])
        #expect(model.people == [margot], "she's still one tap away")
    }

    @Test func facesAppearWhileANameIsTyped() async {
        let title = SearchFixtures.show(30, "Margot's Got Money Troubles", genres: [18])
        tmdb.configure { $0.search = { _ in [title] } }

        let model = await search("margot")
        #expect(model.people == [margot])
        #expect(model.pool.map(\.id) == [30])

        #expect(await search("ma").people.isEmpty, "too little typed to mean anyone")
        await model.search("")
        #expect(model.people.isEmpty)
    }

    @Test func someoneWithOnlyGuestSpotsStillShowsThem() {
        let credits = TmdbFixtures.credits(cast: [
            TmdbFixtures.credit(1, "Talk", character: "Herself", episodes: 2), TmdbFixtures.credit(2, "Chat", episodes: 1, genres: [10_767])
        ])

        let shows = PersonShows(credits, of: TmdbFixtures.person(1, "Someone"))

        #expect(Set(shows.shows.map(\.id)) == [1, 2])
        #expect(shows.roles == [1: .themselves])
        #expect(ShowRole.themselves.title == "as themselves")
    }

    @Test func whenTMDBHasNoCreditsTheSearchGoesOnByTitle() async {
        tmdb.configure { $0.credits = [:] }
        let model = await search("margot robbie shows")
        #expect(model.understood == nil)
        #expect(model.resultsPhase == .loaded)
    }
}
