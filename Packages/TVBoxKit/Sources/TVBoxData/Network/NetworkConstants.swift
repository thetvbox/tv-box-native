import Foundation

/// Endpoints, parameter names, and cache lifetimes of the external services.
nonisolated enum NetworkConstants {
    static let successStatuses = 200..<300
    static let notFoundStatus = 404
    static let serverErrorStatus = 500
    /// How long past its expiry an answer is kept to show when the network is down.
    static let staleGrace: TimeInterval = 604_800
    static let cacheFileExtension = "json"
    static let cacheDirectoryName = "TVBoxData"
    static let unreachablePath = "/dev/null"
    static let cacheKeySeparator = "|"

    nonisolated enum TimeToLive {
        static let sixHours: TimeInterval = 21_600
        static let twelveHours: TimeInterval = 43_200
        static let day: TimeInterval = 86_400
        static let week: TimeInterval = 604_800
        static let month: TimeInterval = 2_592_000
        static let trending = sixHours
        static let discover = sixHours
        static let season = sixHours
        static let providers = twelveHours
        static let showDetail = day
        static let ratings = day
        static let airDates = twelveHours
        static let genres = week
        static let keywords = month
        static let people = week
        static let showFacts = day
        static let providerList = week
        static let tvmazeShowID = month
        static let logo = month
        static let rottenTomatoesPage = month
    }
}

/// Sizes of the image caches, and how finely requested sizes are rounded.
public nonisolated enum ImageConstants {
    public static let memoryCostLimit = memoryMegabytes * bytesPerMegabyte
    static let diskCapacity = diskMegabytes * bytesPerMegabyte
    static let diskDirectoryName = "TVBoxImages"
    static let pixelStep = 64
    static let keySeparator = "#"
    private static let memoryMegabytes = 64
    private static let diskMegabytes = 256
    private static let bytesPerMegabyte = 1_048_576
}

nonisolated enum TmdbAPI {
    static let baseURL = makeURL("https://api.themoviedb.org/3")
    static let imageBase = "https://image.tmdb.org/t/p"
    static let language = "en-US"
    static let defaultRegion = "US"
    static let cachePrefix = "tmdb"
    static let notAdult = "false"
    static let firstPage = "1"
    static let externalIDs = "external_ids"
    static let logoSuffix = ".png"
    static let logoLanguage = "en"
    /// Artwork in the app's language or with no words in it.
    static let logoLanguages = "en,null"
    /// A show's themes and where it streams, asked for along with its details.
    static let factParts = "keywords,watch/providers"
    static let byPopularity = "popularity.desc"
    static let freeToWatch = "flatrate|free|ads"
    static let anyOfSeparator = "|"
    static let allOfSeparator = ","

    nonisolated enum Param {
        static let apiKey = "api_key"
        static let language = "language"
        static let query = "query"
        static let includeAdult = "include_adult"
        static let page = "page"
        static let appendToResponse = "append_to_response"
        static let imageLanguages = "include_image_language"
        static let watchRegion = "watch_region"
        static let sortBy = "sort_by"
        static let withWatchProviders = "with_watch_providers"
        static let withMonetizationTypes = "with_watch_monetization_types"
        static let withGenres = "with_genres"
        static let withoutGenres = "without_genres"
        static let withKeywords = "with_keywords"
        static let withoutKeywords = "without_keywords"
        static let withType = "with_type"
        static let externalSource = "external_source"
        static let withOriginCountry = "with_origin_country"
        static let withOriginalLanguage = "with_original_language"
        static let firstAiredFrom = "first_air_date.gte"
        static let firstAiredTo = "first_air_date.lte"
        static let runtimeAtMost = "with_runtime.lte"
        static let withStatus = "with_status"
        static let voteAverageAtLeast = "vote_average.gte"
        static let voteCountAtLeast = "vote_count.gte"
    }

    static let yearStart = "-01-01"
    static let yearEnd = "-12-31"
    /// TMDB's status codes for Ended and Canceled.
    static let endedStatuses = "3|4"
    /// TMDB's type code for a miniseries.
    static let miniseriesType = "2"
    /// The same two things as a show's own page words them.
    static let endedNames: Set<String> = ["Ended", "Canceled"]
    static let miniseriesName = "Miniseries"
    static let actingDepartment = "Acting"

    static let tvdbSource = "tvdb_id"

    /// IDs joined so TMDB matches any one of them, smallest first so the same choice always shares a cache entry.
    static func anyOf(_ ids: [Int]) -> String {
        joined(ids, by: anyOfSeparator)
    }

    /// IDs joined so TMDB wants every one of them.
    static func allOf(_ ids: [Int]) -> String {
        joined(ids, by: allOfSeparator)
    }

    private static func joined(_ ids: [Int], by separator: String) -> String {
        Set(ids).sorted().map(String.init).joined(separator: separator)
    }

    nonisolated enum Path {
        static let search = "/search/tv"
        static let searchKeywords = "/search/keyword"
        static let searchPeople = "/search/person"
        static let trending = "/trending/tv/week"
        static let genres = "/genre/tv/list"
        static let providerList = "/watch/providers/tv"
        static let discover = "/discover/tv"

        static func show(_ id: Int) -> String { "/tv/\(id)" }
        static func season(show: Int, number: Int) -> String { "/tv/\(show)/season/\(number)" }
        static func watchProviders(_ id: Int) -> String { "/tv/\(id)/watch/providers" }
        static func images(_ id: Int) -> String { "/tv/\(id)/images" }
        static func recommendations(_ id: Int) -> String { "/tv/\(id)/recommendations" }
        static func credits(_ personID: Int) -> String { "/person/\(personID)/tv_credits" }
        static func find(_ externalID: Int) -> String { "/find/\(externalID)" }
    }
}

nonisolated enum OmdbAPI {
    static let baseURL = makeURL("https://www.omdbapi.com/")
    static let cachePrefix = "omdb"
    static let responseTrue = "True"
    static let notAvailable = "N/A"
    static let rottenTomatoesSource = "Rotten Tomatoes"

    nonisolated enum Param {
        static let apiKey = "apikey"
        static let imdbID = "i"
    }
}

/// Trakt's ratings, asked for with the app's own client ID; reading them needs no Trakt account.
nonisolated enum TraktAPI {
    static let baseURL = makeURL("https://api.trakt.tv")
    static let cachePrefix = "trakt"
    static let extended = "extended"
    static let everySource = "all"
    static let json = "application/json"
    static let appName = "TV Box for iOS"
    static let version = "2"
    static let unrated = "unrated"
    static let secureScheme = "https"
    static let rottenTomatoesHost = "rottentomatoes.com"

    static func ratingsPath(_ imdbID: String) -> String { "/shows/\(imdbID)/ratings" }

    nonisolated enum Header {
        static let contentType = "Content-Type"
        static let userAgent = "User-Agent"
        static let version = "trakt-api-version"
        static let key = "trakt-api-key"
    }
}

nonisolated enum TvmazeAPI {
    static let baseURL = makeURL("https://api.tvmaze.com")
    static let cachePrefix = "tvmaze"
    static let lookupPath = "/lookup/shows"
    static let imdbParam = "imdb"

    static func episodesPath(_ showID: Int) -> String { "/shows/\(showID)/episodes" }
}

/// Wikidata's record of where each show lives on other sites; free to use, and asked politely by name.
nonisolated enum WikidataAPI {
    static let baseURL = makeURL("https://www.wikidata.org/w/api.php")
    static let cachePrefix = "wikidata"
    static let rottenTomatoesProperty = "P1258"
    static let rottenTomatoesBase = makeURL("https://www.rottentomatoes.com")
    /// What a show's page starts with, as opposed to a movie's.
    static let showPath = "tv/"

    nonisolated enum Param {
        static let action = "action"
        static let entity = "entity"
        static let property = "property"
        static let format = "format"
    }

    static let claimsAction = "wbgetclaims"
    static let json = "json"
}

/// A service's address; a mistyped one turns into an address every request fails on, rather than a crash.
nonisolated func makeURL(_ string: String) -> URL {
    URL(string: string) ?? URL(filePath: NetworkConstants.unreachablePath)
}
