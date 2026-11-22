import Foundation
import os

/// Reads IMDb and Rotten Tomatoes scores from OMDb.
public nonisolated protocol OmdbService: Sendable {
    func externalRatings(imdbID: String?) async -> ExternalRatings?
}

/// OMDb over HTTP; any failure means the scores are simply unavailable.
public nonisolated final class OmdbClient: OmdbService {
    private let http: CachedHTTPClient
    private let apiKey: String
    private let baseURL: URL
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public convenience init(http: CachedHTTPClient, apiKey: String) {
        self.init(http: http, apiKey: apiKey, baseURL: OmdbAPI.baseURL)
    }

    public init(http: CachedHTTPClient, apiKey: String, baseURL: URL) {
        self.http = http
        self.apiKey = apiKey
        self.baseURL = baseURL
    }

    public func externalRatings(imdbID: String?) async -> ExternalRatings? {
        guard !apiKey.isEmpty, let imdbID, !imdbID.isEmpty else { return nil }
        do {
            let response = try await http.decoded(OmdbResponse.self, for: request(imdbID: imdbID))
            return response.externalRatings
        } catch {
            logger.error("OMDb lookup failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func request(imdbID: String) -> APIRequest {
        let items = [
            URLQueryItem(name: OmdbAPI.Param.apiKey, value: apiKey),
            URLQueryItem(name: OmdbAPI.Param.imdbID, value: imdbID)
        ]
        return APIRequest(
            url: baseURL.appending(queryItems: items),
            cacheKey: [OmdbAPI.cachePrefix, imdbID].joined(separator: NetworkConstants.cacheKeySeparator),
            timeToLive: NetworkConstants.TimeToLive.ratings
        )
    }
}

private nonisolated struct OmdbResponse: Decodable, Sendable {
    let response: String
    let imdbRating: String?
    let ratings: [OmdbRating]?

    enum CodingKeys: String, CodingKey {
        case response = "Response"
        case imdbRating
        case ratings = "Ratings"
    }

    var externalRatings: ExternalRatings? {
        guard response == OmdbAPI.responseTrue else { return nil }
        let imdb = imdbRating.flatMap { $0 == OmdbAPI.notAvailable ? nil : Double($0) }
        let tomatoes = ratings?.first { $0.source == OmdbAPI.rottenTomatoesSource }.flatMap { Int($0.value.prefix(while: \.isNumber)) }
        return imdb == nil && tomatoes == nil ? nil : ExternalRatings(imdbRating: imdb, rottenTomatoesScore: tomatoes)
    }
}

private nonisolated struct OmdbRating: Decodable, Sendable {
    let source: String
    let value: String

    enum CodingKeys: String, CodingKey {
        case source = "Source"
        case value = "Value"
    }
}
