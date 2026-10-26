import Foundation
import os

/// Reads corrected episode air dates from TVmaze.
public nonisolated protocol TvmazeService: Sendable {
    func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String]
}

/// TVmaze over HTTP; any failure means no corrections are available.
public nonisolated final class TvmazeClient: TvmazeService {
    private let http: CachedHTTPClient
    private let baseURL: URL
    private let unknownShows = OSAllocatedUnfairLock(initialState: Set<String>())
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.networkCategory)

    public convenience init(http: CachedHTTPClient) {
        self.init(http: http, baseURL: TvmazeAPI.baseURL)
    }

    public init(http: CachedHTTPClient, baseURL: URL) {
        self.http = http
        self.baseURL = baseURL
    }

    public func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String] {
        guard let imdbID, !imdbID.isEmpty, !unknownShows.withLock({ $0.contains(imdbID) }) else { return [:] }
        do {
            let show = try await http.decoded(TvmazeShow.self, for: lookupRequest(imdbID: imdbID))
            let episodes = try await http.decoded([TvmazeEpisode].self, for: episodesRequest(showID: show.id))
            return Dictionary(episodes.compactMap(\.datedKey), uniquingKeysWith: { first, _ in first })
        } catch DataError.notFound {
            unknownShows.withLock { _ = $0.insert(imdbID) }
            return [:]
        } catch {
            logger.error("TVmaze lookup failed: \(error.localizedDescription, privacy: .public)")
            return [:]
        }
    }

    private func lookupRequest(imdbID: String) -> APIRequest {
        let items = [URLQueryItem(name: TvmazeAPI.imdbParam, value: imdbID)]
        return APIRequest(
            url: baseURL.appending(path: TvmazeAPI.lookupPath).appending(queryItems: items),
            cacheKey: [TvmazeAPI.cachePrefix, TvmazeAPI.lookupPath, imdbID].joined(separator: "|"),
            timeToLive: NetworkConstants.TimeToLive.tvmazeShowID
        )
    }

    private func episodesRequest(showID: Int) -> APIRequest {
        let path = TvmazeAPI.episodesPath(showID)
        return APIRequest(
            url: baseURL.appending(path: path),
            cacheKey: [TvmazeAPI.cachePrefix, path].joined(separator: "|"),
            timeToLive: NetworkConstants.TimeToLive.airDates
        )
    }
}

private nonisolated struct TvmazeShow: Decodable, Sendable {
    let id: Int
}

private nonisolated struct TvmazeEpisode: Decodable, Sendable {
    let season: Int
    let number: Int?
    let airdate: String?

    var datedKey: (EpisodeKey, String)? {
        guard let number, let airdate, !airdate.isEmpty else { return nil }
        return (EpisodeKey(season: season, episode: number), airdate)
    }
}
