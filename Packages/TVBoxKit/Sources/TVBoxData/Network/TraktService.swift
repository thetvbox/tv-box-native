import Foundation
import os

/// Reads IMDb and Rotten Tomatoes scores, and a show's Rotten Tomatoes page, from Trakt.
public nonisolated protocol TraktService: Sendable {
    func scores(imdbID: String?) async -> ExternalRatings?
}

/// Trakt over HTTP, which knows new and foreign shows OMDb doesn't yet; any failure means its scores are simply unavailable.
public nonisolated final class TraktClient: TraktService {
    private let http: CachedHTTPClient
    private let clientID: String
    private let baseURL: URL
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public convenience init(http: CachedHTTPClient, clientID: String) {
        self.init(http: http, clientID: clientID, baseURL: TraktAPI.baseURL)
    }

    public init(http: CachedHTTPClient, clientID: String, baseURL: URL) {
        self.http = http
        self.clientID = clientID
        self.baseURL = baseURL
    }

    public func scores(imdbID: String?) async -> ExternalRatings? {
        guard !clientID.isEmpty, let imdbID, !imdbID.isEmpty else { return nil }
        do {
            return try await http.decoded(TraktRatings.self, for: request(imdbID: imdbID)).scores
        } catch {
            logger.error("Trakt lookup failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func request(imdbID: String) -> APIRequest {
        APIRequest(
            url: baseURL.appending(path: TraktAPI.ratingsPath(imdbID))
                .appending(queryItems: [URLQueryItem(name: TraktAPI.extended, value: TraktAPI.everySource)]),
            cacheKey: [TraktAPI.cachePrefix, imdbID].joined(separator: NetworkConstants.cacheKeySeparator),
            timeToLive: NetworkConstants.TimeToLive.ratings,
            headers: [
                TraktAPI.Header.contentType: TraktAPI.json,
                TraktAPI.Header.userAgent: TraktAPI.appName,
                TraktAPI.Header.version: TraktAPI.version,
                TraktAPI.Header.key: clientID
            ]
        )
    }
}

/// Trakt's answer, where a show too few have rated on a site is marked unrated, with a null or a zero.
private nonisolated struct TraktRatings: Decodable, Sendable {
    let imdb: TraktSource?
    let tomatoes: TraktTomatoes?

    enum CodingKeys: String, CodingKey {
        case imdb
        case tomatoes = "rotten_tomatoes"
    }

    var scores: ExternalRatings {
        ExternalRatings(
            imdbRating: imdb?.rating.flatMap { $0 > 0 ? $0 : nil },
            rottenTomatoesScore: Self.percent(tomatoes?.rating, state: tomatoes?.state),
            audienceScore: Self.percent(tomatoes?.userRating, state: tomatoes?.userState),
            rottenTomatoesPage: tomatoes?.link.flatMap(Self.page)
        )
    }

    private static func percent(_ value: Double?, state: String?) -> Int? {
        state == TraktAPI.unrated ? nil : value.map { Int($0.rounded()) }
    }

    /// The link, only when it really goes to Rotten Tomatoes.
    private static func page(_ link: String) -> URL? {
        guard let url = URL(string: link), url.scheme == TraktAPI.secureScheme, let host = url.host(),
              host == TraktAPI.rottenTomatoesHost || host.hasSuffix("." + TraktAPI.rottenTomatoesHost) else { return nil }
        return url
    }
}

private nonisolated struct TraktSource: Decodable, Sendable {
    let rating: Double?
}

private nonisolated struct TraktTomatoes: Decodable, Sendable {
    let rating: Double?
    let state: String?
    let userRating: Double?
    let userState: String?
    let link: String?

    enum CodingKeys: String, CodingKey {
        case rating
        case state
        case userRating = "user_rating"
        case userState = "user_state"
        case link
    }
}
