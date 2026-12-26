import Foundation
import Testing
@testable import TVBoxData

struct ShowQueryTests {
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

    @Test func aPageOfFiltersIsToldFromASearchInWords() {
        #expect(ShowQuery.browse(providerIDs: [8], genreIDs: [18], region: "US").isBrowse)
        #expect(!ShowQuery { $0.genreIDs = [18] }.isBrowse)
    }
}
