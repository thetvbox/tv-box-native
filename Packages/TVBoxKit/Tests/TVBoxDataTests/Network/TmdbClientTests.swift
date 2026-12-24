import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct TmdbClientTests {
    private static let show = #"{"id":1,"name":"Severance","poster_path":"/p.jpg","first_air_date":"2022-02-18","#
        + #""vote_average":8.4,"genre_ids":[18]}"#
    private static let detail = """
    {"id":1,"name":"Severance","overview":"Work.","poster_path":"/p.jpg","backdrop_path":null,"first_air_date":"2022-02-18",\
    "genres":[{"id":18,"name":"Drama"}],"number_of_seasons":2,"number_of_episodes":19,"status":"Returning Series",\
    "origin_country":["US"],"original_language":"en",\
    "seasons":[{"id":10,"season_number":1,"name":"Season 1","episode_count":9,"poster_path":null,"air_date":"2022-02-18"}],\
    "external_ids":{"imdb_id":"tt11280740"}}
    """

    private func makeClient(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse,
        apiKey: String = "secret"
    ) -> (TmdbClient, StubServer) {
        let server = StubServer(handler: handler)
        let http = TestCache().client(session: server.session)
        return (TmdbClient(http: http, apiKey: apiKey, baseURL: server.url), server)
    }

    @Test func searchingReturnsTheMatchesAndSendsTheQuery() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[\#(Self.show)]}"#) }
        let results = try await client.searchShows(query: "Severance")

        #expect(results.map(\.name) == ["Severance"])
        #expect(results.first?.ref == ShowRef(id: 1, name: "Severance", posterPath: "/p.jpg"))
        let request = try #require(server.requests.first)
        #expect(request.path == "/search/tv")
        #expect(request.query.contains("query=Severance"))
        #expect(request.query.contains("api_key=secret"))
        #expect(request.query.contains("language=en-US"))
        #expect(request.query.contains("include_adult=false"))
    }

    @Test func aShowsTitleArtIsTheBestLikedInTheAppsLanguage() async throws {
        let logo = { (path: String, language: String, votes: Double) in
            #"{"file_path":"\#(path)","aspect_ratio":2.5,"iso_639_1":\#(language),"vote_average":\#(votes)}"#
        }
        let english = [logo("/a.png", #""en""#, 1), logo("/b.png", #""en""#, 5), logo("/c.svg", #""en""#, 9), logo("/d.png", "null", 9)]
        let few = #"{"logos":[\#(logo("/d.png", "null", 9))]}"#
        let many = #"{"logos":[\#(english.joined(separator: ","))]}"#
        let (client, server) = makeClient({ request in .json(request.path.contains("/1/") ? many : few) })

        #expect(try await client.titleLogo(showID: 1)?.filePath == "/b.png")
        #expect(try await client.titleLogo(showID: 2)?.filePath == "/d.png")
        #expect(server.requests.first?.query.contains("include_image_language=en,null") == true)
    }

    @Test func aBlankSearchMakesNoRequest() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[]}"#) }
        #expect(try await client.searchShows(query: "   ").isEmpty)
        #expect(server.requests.isEmpty)
    }

    @Test func searchesAreNeverCached() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[]}"#) }
        _ = try await client.searchShows(query: "a")
        _ = try await client.searchShows(query: "a")
        #expect(server.requests.count == 2)
    }

    @Test func trendingShowsAreCached() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[\#(Self.show)]}"#) }
        _ = try await client.trendingShows()
        let again = try await client.trendingShows()

        #expect(again.count == 1)
        #expect(server.requests.count == 1)
        #expect(server.requests.first?.path == "/trending/tv/week")
    }

    @Test func aTvdbIDFindsItsShowOnTmdbOrNothing() async throws {
        let (client, server) = makeClient { request in
            request.path.hasSuffix("/371980") ? .json(#"{"tv_results":[\#(Self.show)]}"#) : .json(#"{"tv_results":[]}"#)
        }

        #expect(try await client.findShow(tvdbID: 371980)?.name == "Severance")
        #expect(try await client.findShow(tvdbID: 1) == nil)
        #expect(server.requests.first?.path == "/find/371980")
        #expect(server.requests.first?.query.contains("external_source=tvdb_id") == true)
    }

    @Test func recommendationsAreReadForAShow() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[\#(Self.show)]}"#) }

        #expect(try await client.recommendations(showID: 7).map(\.id) == [1])
        #expect(server.requests.first?.path == "/tv/7/recommendations")
    }

    @Test func genresAreRead() async throws {
        let (client, server) = makeClient { _ in .json(#"{"genres":[{"id":18,"name":"Drama"}]}"#) }
        let genres = try await client.tvGenres()

        #expect(genres.map(\.name) == ["Drama"])
        #expect(server.requests.first?.path == "/genre/tv/list")
    }

    @Test func showDetailIncludesExternalIDs() async throws {
        let (client, server) = makeClient { _ in .json(Self.detail) }
        let detail = try await client.showDetail(id: 1)

        #expect(detail.externalIDs?.imdbID == "tt11280740")
        #expect(detail.seasons.first?.episodeCount == 9)
        #expect(detail.ref == ShowRef(id: 1, name: "Severance", posterPath: "/p.jpg"))
        let request = try #require(server.requests.first)
        #expect(request.path == "/tv/1")
        #expect(request.query.contains("append_to_response=external_ids"))
    }

    @Test func seasonDetailReadsTheEpisodes() async throws {
        let body = """
        {"id":10,"season_number":1,"name":"Season 1","air_date":"2022-02-18","episodes":[\
        {"id":100,"episode_number":1,"season_number":1,"name":"Pilot","overview":"","still_path":null,\
        "air_date":"2022-02-18","runtime":55}]}
        """
        let (client, server) = makeClient { _ in .json(body) }
        let season = try await client.seasonDetail(showID: 1, seasonNumber: 1)

        #expect(season.episodes.first?.key == EpisodeKey(season: 1, episode: 1))
        #expect(season.episodes.first?.runtime == 55)
        #expect(server.requests.first?.path == "/tv/1/season/1")
    }

    @Test func watchProvidersAreReadByRegion() async throws {
        let body = #"{"id":1,"results":{"US":{"link":null,"flatrate":[{"provider_id":8,"provider_name":"Netflix","#
            + #""logo_path":"/n.jpg","display_priority":1}]}}}"#
        let (client, server) = makeClient { _ in .json(body) }
        let providers = try await client.watchProviders(showID: 1)

        #expect(providers.results["US"]?.flatrate?.first?.providerName == "Netflix")
        #expect(server.requests.first?.path == "/tv/1/watch/providers")
    }

    @Test func providerListsAreSortedByTheRegionsPriority() async throws {
        let body = """
        {"results":[\
        {"provider_id":2,"provider_name":"Second","logo_path":null,"display_priority":1,"display_priorities":{"US":9}},\
        {"provider_id":1,"provider_name":"First","logo_path":null,"display_priority":5,"display_priorities":{"US":2}},\
        {"provider_id":3,"provider_name":"Global","logo_path":null,"display_priority":4,"display_priorities":{}}]}
        """
        let (client, server) = makeClient { _ in .json(body) }
        let providers = try await client.allTvProviders(region: "US")

        #expect(providers.map(\.providerName) == ["First", "Global", "Second"])
        #expect(server.requests.first?.query.contains("watch_region=US") == true)
    }

    @Test func withoutAnAPIKeyEveryCallIsNotConfigured() async {
        let (client, server) = makeClient({ _ in .json("{}") }, apiKey: "")

        await #expect(throws: DataError.notConfigured) { try await client.trendingShows() }
        await #expect(throws: DataError.notConfigured) { try await client.searchShows(query: "a") }
        #expect(server.requests.isEmpty)
    }

    @Test func aServerErrorSurfaces() async {
        let (client, _) = makeClient { _ in .json("{}", status: 500) }
        await #expect(throws: DataError.requestFailed(status: 500)) { try await client.showDetail(id: 1) }
    }

    @Test func discoverReadsTwoPagesOfPopularShowsOnTheProvidersAndGenres() async throws {
        let other = Self.show.replacingOccurrences(of: #""id":1"#, with: #""id":2"#)
        let (client, server) = makeClient { request in
            request.query.contains("page=1") ? .json(#"{"results":[\#(Self.show)]}"#) : .json(#"{"results":[\#(Self.show),\#(other)]}"#)
        }
        let shows = try await client.discoverShows(providerIDs: [337, 8, 8], genreIDs: [18], region: "GB")

        #expect(shows.map(\.id) == [1, 2])
        let queries = server.requests.map(\.decodedQuery)
        #expect(server.requests.map(\.path) == ["/discover/tv", "/discover/tv"])
        #expect(queries.allSatisfy { $0.contains("with_watch_providers=8|337") })
        #expect(queries.allSatisfy { $0.contains("watch_region=GB") })
        #expect(queries.allSatisfy { $0.contains("with_watch_monetization_types=flatrate|free|ads") })
        #expect(queries.allSatisfy { $0.contains("with_genres=18") })
        #expect(queries.allSatisfy { $0.contains("sort_by=popularity.desc") })
        #expect(queries.contains { $0.contains("page=1") } && queries.contains { $0.contains("page=2") })
    }

    @Test func discoverByGenreAloneSendsNoProviderOrRegion() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[]}"#) }
        _ = try await client.discoverShows(providerIDs: [], genreIDs: [35], region: "US")

        let query = try #require(server.requests.first?.decodedQuery)
        #expect(!query.contains("with_watch_providers"))
        #expect(!query.contains("watch_region"))
        #expect(query.contains("with_genres=35"))
    }

    @Test func discoverIsCachedForTheSameChoice() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[]}"#) }
        _ = try await client.discoverShows(providerIDs: [8, 337], genreIDs: [], region: "US")
        _ = try await client.discoverShows(providerIDs: [337, 8], genreIDs: [], region: "US")
        #expect(server.requests.count == 2)
    }

    @Test func aFailedDiscoverPageSurfaces() async {
        let (client, _) = makeClient { request in
            request.query.contains("page=2") ? .json("{}", status: 500) : .json(#"{"results":[]}"#)
        }
        await #expect(throws: DataError.requestFailed(status: 500)) {
            try await client.discoverShows(providerIDs: [8], genreIDs: [], region: "US")
        }
    }

    @Test func theDefaultInitialiserSendsRequestsToTheTmdbApiPath() async throws {
        let server = StubServer(host: "api.themoviedb.org") { _ in .json(#"{"results":[]}"#) }
        let client = TmdbClient(http: TestCache().client(session: server.session), apiKey: "secret")

        _ = try await client.trendingShows()

        #expect(server.requests.first?.path.hasPrefix("/3/") == true)
        #expect(server.requests.first?.query.contains("api_key=secret") == true)
    }

    @Test func aShowWithMissingTextFieldsStillDecodes() async throws {
        let body = """
        {"id":1,"name":"Severance","overview":null,"poster_path":null,"backdrop_path":null,"first_air_date":null,\
        "genres":[],"number_of_seasons":1,"number_of_episodes":null,"status":null,"origin_country":[],\
        "original_language":null,"seasons":[],"external_ids":null}
        """
        let (client, _) = makeClient { _ in .json(body) }

        let show = try await client.showDetail(id: 1)

        #expect(show.name == "Severance")
        #expect(show.overview == nil)
        #expect(show.numberOfEpisodes == nil)
    }

    @Test func aPlainWordsQueryDiscoversTheFirstPagesOfWellKnownShows() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[{"id":1,"name":"Broadchurch","vote_average":7.9}]}"#) }

        let shows = try await client.discoverShows(matching: ShowQuery { $0.genreIDs = [9_648]; $0.originCountry = "GB" })

        #expect(shows.map(\.name) == ["Broadchurch"])
        let query = try #require(server.requests.first?.decodedQuery)
        #expect(query.contains("with_origin_country=GB"))
        #expect(query.contains("vote_count.gte=30"))
        #expect(server.requests.count == DataLimits.discoverPageCount)
    }

    @Test func keywordsAreFoundByTheirWords() async throws {
        let (client, server) = makeClient { _ in .json(#"{"results":[{"id":1,"name":"horror"}]}"#) }

        let keywords = try await client.keywords(matching: "horror")

        #expect(keywords == [TmdbKeyword(id: 1, name: "horror")])
        #expect(server.requests.first?.path.hasSuffix("/search/keyword") == true)
    }

    @Test func aQueryBecomesDiscoverParameters() {
        let query = ShowQuery {
            $0.genreIDs = [18, 9_648]
            $0.originCountry = "GB"
            $0.firstYear = 2_010
            $0.longestEpisode = 45
            $0.endedOnly = true
        }

        #expect(query.parameters["with_genres"] == "18,9648")
        #expect(query.parameters["with_origin_country"] == "GB")
        #expect(query.parameters["first_air_date.gte"] == "2010-01-01")
        #expect(query.parameters["with_runtime.lte"] == "45")
        #expect(query.parameters["with_status"] == "3|4")
        #expect(query.parameters["first_air_date.lte"] == nil)
        #expect(query.parameters["with_keywords"] == nil)
        #expect(query.parameters["with_watch_providers"] == nil)
    }

    @Test func themesServicesAndExclusionsBecomeDiscoverParameters() {
        var query = ShowQuery {
            $0.anyGenreIDs = [35, 18]
            $0.keywordGroups = [[2, 1]]
            $0.excludedGenreIDs = [16]
            $0.excludedKeywordIDs = [9]
            $0.providerIDs = [8]
            $0.lastYear = 1_999
            $0.miniseriesOnly = true
            $0.minimumScore = 8
        }

        #expect(query.parameters["with_genres"] == "18|35")
        #expect(query.parameters["with_keywords"] == "1|2", "any kind of a lone theme")
        #expect(query.parameters["without_genres"] == "16")
        #expect(query.parameters["without_keywords"] == "9")
        #expect(query.parameters["with_watch_providers"] == "8")
        #expect(query.parameters["watch_region"] == "US")
        #expect(query.parameters["first_air_date.lte"] == "1999-12-31")
        #expect(query.parameters["with_type"] == "2")
        #expect(query.parameters["vote_average.gte"] == "8.0")
        query.keywordGroups.append([7, 5])
        #expect(query.parameters["with_keywords"] == "2,7", "every one of several themes")
    }
}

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

    @Test func likenessCountsTheEditsBetweenTwoNames() {
        #expect(Likeness.share(of: "", and: "") == 0)
        #expect(Likeness.share(of: "dark", and: "dark") == 1)
        #expect(Likeness.share(of: "severence", and: "severance") > 0.85)
        #expect(Likeness.share(of: "dark", and: "lost") < 0.3)
    }
}
