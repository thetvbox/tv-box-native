import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct TmdbPeopleTests {
    private func makeClient(_ json: String) -> (TmdbClient, StubServer) {
        let server = StubServer { _ in .json(json) }
        let http = TestCache().client(session: server.session)
        return (TmdbClient(http: http, apiKey: "secret", baseURL: server.url), server)
    }

    @Test func peopleAreFoundByNameWithHowKnownTheyAre() async throws {
        let (client, server) = makeClient("""
        {"results":[{"id":234352,"name":"Margot Robbie","profile_path":"/m.jpg","known_for_department":"Acting",\
        "known_for":[{"id":1,"vote_count":22000},{"id":2}]},{"id":9,"name":"Margot Somebody"}]}
        """)

        let people = try await client.people(named: "Margot")

        #expect(people.map(\.isWellKnown) == [true, false])
        #expect(people.first?.isActor == true)
        #expect(people.first?.profilePath == "/m.jpg")
        #expect(server.requests.first?.path == "/search/person")
        #expect(try await client.people(named: "").isEmpty)
        #expect(server.requests.count == 1)
    }

    @Test func someonesCreditsCarryThePartAndTheJob() async throws {
        let show = #""id":7,"name":"Pan Am","vote_average":6.9"#
        let (client, server) = makeClient("""
        {"cast":[{\(show),"character":"Laura Cameron","episode_count":14,"vote_count":150}],"crew":[{\(show),"job":"Executive Producer"}]}
        """)

        let credits = try await client.tvCredits(personID: 234_352)

        #expect(credits.cast.first?.show.name == "Pan Am")
        #expect(credits.cast.first?.character == "Laura Cameron")
        #expect(credits.cast.first?.episodes == 14)
        #expect(credits.cast.first?.votes == 150)
        #expect(credits.crew.first?.job == "Executive Producer")
        #expect(credits.crew.first?.episodes == 0)
        #expect(server.requests.first?.path == "/person/234352/tv_credits")
    }

    @Test func aShowsFactsSayWhatItsSummaryDoesnt() async throws {
        let (client, server) = makeClient("""
        {"status":"Ended","type":"Miniseries","created_by":[{"id":5,"name":"Phoebe"}],"episode_run_time":[],\
        "last_episode_to_air":{"runtime":27},"keywords":{"results":[{"id":1,"name":"horror"}]},\
        "watch/providers":{"results":{"US":{"flatrate":[{"provider_id":8,"provider_name":"Netflix","display_priority":1}]}}}}
        """)

        let facts = try await client.showFacts(id: 7)

        #expect(facts.creators.map(\.name) == ["Phoebe"])
        #expect(facts.runtime == 27)
        #expect(facts.providerIDs(in: "US") == [8])
        #expect(facts.providerIDs(in: "GB").isEmpty)
        #expect(server.requests.first?.query.contains("append_to_response=keywords,watch") == true)
        let fits: [(inout ShowQuery) -> Void] = [
            { $0.keywordGroups = [[1, 2]] }, { $0.providerIDs = [8] }, { $0.longestEpisode = 30 }, { $0.endedOnly = true },
            { $0.miniseriesOnly = true }, { $0.excludedKeywordIDs = [9] }
        ]
        #expect(fits.allSatisfy { ShowQuery($0).allows(facts) })
        let misfits: [(inout ShowQuery) -> Void] = [
            { $0.keywordGroups = [[1], [2]] }, { $0.providerIDs = [9] }, { $0.longestEpisode = 20 }, { $0.excludedKeywordIDs = [1] }
        ]
        #expect(misfits.allSatisfy { !ShowQuery($0).allows(facts) })
        let running = TmdbFixtures.facts()
        #expect(!ShowQuery { $0.endedOnly = true }.allows(running))
        #expect(!ShowQuery { $0.miniseriesOnly = true }.allows(running))
        #expect(!ShowQuery { $0.longestEpisode = 60 }.allows(running), "an unknown length can't be promised")
    }
}
