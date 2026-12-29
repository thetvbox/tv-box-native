import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport
@testable import TVBoxImport

/// Only what's relevant gets through: TV rather than movies, and shows rather than the words around them.
@MainActor
struct RelevanceTests {
    @Test func aShowTMDBNoLongerHasIsUnknownRatherThanAFailure() async {
        let tmdb = FakeTmdbService()
        tmdb.configure { $0.failure = .notFound }
        guard case .unknown = await ShowMatcher(tmdb: tmdb).lookUp(ImportedShowID(tmdb: 1, tvdb: nil, title: "Gone")) else {
            Issue.record("expected an unknown show")
            return
        }
    }

    @Test(arguments: [
        "A NETFLIX SERIES", "ONLYON NETFLIX APRIL 24", "Now Streaming", "Official Trailer", "New Episodes Fridays", "Rotten Tomatoes",
        "Share", "www.netflix.com/you", "https://tvbox.app", "9:41", "Coming Soon", "Sign In", "12345", "Season Premiere", "@netflix"
    ])
    func wordsAroundAShowArentShows(_ line: String) {
        #expect(!Relevance.couldBeTitle(line))
    }

    @Test(arguments: [
        "You", "Severance", "The Late Show", "Stranger Things", "A Series of Unfortunate Events", "Only Murders in the Building"
    ])
    func showsAreShows(_ line: String) {
        #expect(Relevance.couldBeTitle(line))
    }

    @Test(arguments: [
        "Recently watched", "Shows I've watched:", "Currently Watching", "Watched this year", "My Watchlist",
        "Watch History", "Continue Watching"
    ])
    func headingsNameNoShow(_ line: String) {
        #expect(Relevance.isHeading(line))
        #expect(EpisodePatterns.claims(in: "\(line)\nSeverance S1E1").map(\.title) == ["Severance"])
    }

    @Test(arguments: ["Severance watched", "Watched Severance", "The Watcher", "What We Do in the Shadows", "Last Week Tonight"])
    func linesWithAShowAreNoHeading(_ line: String) {
        #expect(!Relevance.isHeading(line))
    }

    @Test func netflixsHistoryIsReadEpisodeByEpisodeAndItsMoviesLeftOut() throws {
        let rows = [
            ["Title", "Date"], ["You: Season 5: The Luckiest Guy in NY", "4/26/25"],
            ["Leave the World Behind", "4/20/25"],
            ["Stranger Things: Stranger Things 4: Chapter One: The Hellfire Club", "5/28/22"],
            ["Beef: Limited Series: Episode 2", "4/8/23"],
            ["Knives Out: Extended", "1/2/23"]
        ]
        let reading = TableReader.read(rows, columns: try #require(TableReader.columns(of: rows)))

        #expect(reading.claims.map(\.title) == ["You", "Stranger Things", "Beef"])
        #expect(reading.claims.map(\.span) == [
            .titled(season: 5, name: "The Luckiest Guy in NY"), .titled(season: 4, name: "Chapter One: The Hellfire Club"),
            .episodes(season: 1, first: 2, last: 2)
        ])
        #expect(reading.leftOut == 2)
        #expect(EpisodeTitle.read("Severance") == nil)
    }

    @Test func aKindColumnLeavesMoviesOut() throws {
        let rows = [
            ["Name", "Title Type", "Season"], ["Andor", "TV Series", "1"], ["Dune", "Movie", ""],
            ["Dune", "Video Game", ""], ["Silo", "", "2"]
        ]
        let reading = TableReader.read(rows, columns: try #require(TableReader.columns(of: rows)))

        #expect(reading.claims.map(\.title) == ["Andor", "Silo"])
        #expect(reading.leftOut == 2)
    }

    @Test func whatTheModelSaysIsHeldToWhatTheTextSays() {
        let whole = WatchClaim(title: "You", span: .show)
        #expect(whole.backed(by: "YOU only on Netflix").span == .unspecified)
        #expect(whole.backed(by: "Finished You").span == .show)
        let season = WatchClaim(title: "You", span: .season(2))
        #expect(season.backed(by: "You").span == .unspecified)
        #expect(season.backed(by: "You, second season").span == .season(2))
        #expect(WatchClaim(title: "You", span: .unspecified).backed(by: "").span == .unspecified)
    }

    @Test func episodesAreFoundByNameInTheSeasonGivenOrAnyOther() async {
        let tmdb = FakeTmdbService()
        let match = MatchedShow(
            show: ShowRef(id: 1, name: "Money Heist", posterPath: nil), totalEpisodes: 4, alternatives: [], isExact: true,
            seasons: [TmdbFixtures.seasonSummary(number: 1, episodes: 2), TmdbFixtures.seasonSummary(number: 2, episodes: 2)]
        )
        tmdb.configure { answers in
            answers.seasons = [1: [
                1: TmdbFixtures.seasonDetail(season: 1, episodes: [
                    TmdbFixtures.episode(season: 1, number: 1, airDate: "2017-05-02", name: "Efectuar lo acordado")
                ]),
                2: TmdbFixtures.seasonDetail(season: 2, episodes: [
                    TmdbFixtures.episode(season: 2, number: 2, airDate: "2017-10-23", name: "Bella ciao")
                ])
            ]]
        }
        let speller = EpisodeSpeller(tmdb: tmdb, now: { .now })

        let read = await speller.episodes([
            WatchClaim(title: "Money Heist", span: .titled(season: 1, name: "Efectuar lo acordado")),
            WatchClaim(title: "Money Heist", span: .titled(season: 1, name: "Bella Ciao")),
            WatchClaim(title: "Money Heist", span: .titled(season: nil, name: "Nowhere to be found"))
        ], of: match)

        #expect(read.map { "S\($0.season)E\($0.episode)" } == ["S1E1", "S2E2"])
    }
}
