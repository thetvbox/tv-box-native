import Foundation
import os

/// Finds a show's own page on Rotten Tomatoes.
public nonisolated protocol RottenTomatoesPages: Sendable {
    func page(wikidataID: String?) async -> URL?
}

/// Reads the page from Wikidata, since Rotten Tomatoes has no open list of its shows; any failure means the page isn't known.
public nonisolated final class WikidataClient: RottenTomatoesPages {
    private let http: CachedHTTPClient
    private let baseURL: URL
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public convenience init(http: CachedHTTPClient) {
        self.init(http: http, baseURL: WikidataAPI.baseURL)
    }

    public init(http: CachedHTTPClient, baseURL: URL) {
        self.http = http
        self.baseURL = baseURL
    }

    public func page(wikidataID: String?) async -> URL? {
        guard let wikidataID, !wikidataID.isEmpty else { return nil }
        do {
            let answer = try await http.decoded(WikidataClaims.self, for: request(wikidataID: wikidataID))
            let path = answer.values.first { $0.hasPrefix(WikidataAPI.showPath) }
            return path.map { WikidataAPI.rottenTomatoesBase.appending(path: $0) }
        } catch {
            logger.error("Wikidata lookup failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func request(wikidataID: String) -> APIRequest {
        let items = [
            URLQueryItem(name: WikidataAPI.Param.action, value: WikidataAPI.claimsAction),
            URLQueryItem(name: WikidataAPI.Param.entity, value: wikidataID),
            URLQueryItem(name: WikidataAPI.Param.property, value: WikidataAPI.rottenTomatoesProperty),
            URLQueryItem(name: WikidataAPI.Param.format, value: WikidataAPI.json)
        ]
        return APIRequest(
            url: baseURL.appending(queryItems: items),
            cacheKey: [WikidataAPI.cachePrefix, wikidataID].joined(separator: NetworkConstants.cacheKeySeparator),
            timeToLive: NetworkConstants.TimeToLive.rottenTomatoesPage
        )
    }
}

/// What Wikidata states about one property; a show it states nothing about answers with an empty list.
private nonisolated struct WikidataClaims: Decodable, Sendable {
    let values: [String]

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // With nothing stated, Wikidata sends a list instead of a dictionary.
        let claims = try? container.decode([String: [WikidataClaim]].self, forKey: .claims)
        values = (claims?[WikidataAPI.rottenTomatoesProperty] ?? []).compactMap(\.mainsnak.datavalue?.value)
    }

    enum CodingKeys: String, CodingKey {
        case claims
    }
}

private nonisolated struct WikidataClaim: Decodable, Sendable {
    let mainsnak: WikidataSnak
}

private nonisolated struct WikidataSnak: Decodable, Sendable {
    let datavalue: WikidataValue?
}

private nonisolated struct WikidataValue: Decodable, Sendable {
    let value: String
}
