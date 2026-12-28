import Foundation
import os

/// Reads when episodes air and the streamer's season sizes from TVmaze.
public nonisolated protocol TvmazeService: Sendable {
    func schedule(imdbID: String?) async -> EpisodeSchedule
    func seasonSizes(imdbID: String?) async -> [Int]?
}

/// TVmaze over HTTP; any failure means an empty schedule.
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

    public func schedule(imdbID: String?) async -> EpisodeSchedule {
        guard let episodes = await episodes(imdbID: imdbID) else { return EpisodeSchedule() }
        return EpisodeSchedule(entries: Dictionary(episodes.compactMap(\.entry), uniquingKeysWith: { first, _ in first }))
    }

    /// Episodes per regular season in TVmaze's numbering, which follows the streamer; nil when TVmaze has none.
    public func seasonSizes(imdbID: String?) async -> [Int]? {
        guard let episodes = await episodes(imdbID: imdbID) else { return nil }
        let counts = Dictionary(grouping: episodes.filter(\.isNumberedRegularEpisode), by: \.season).mapValues(\.count)
        guard !counts.isEmpty else { return nil }
        return counts.keys.sorted().compactMap { counts[$0] }
    }

    /// Every TVmaze episode of a show, or nil when TVmaze doesn't know it or can't be reached.
    private func episodes(imdbID: String?) async -> [TvmazeEpisode]? {
        guard let imdbID, !imdbID.isEmpty, !unknownShows.withLock({ $0.contains(imdbID) }) else { return nil }
        do {
            let show = try await http.decoded(TvmazeShow.self, for: lookupRequest(imdbID: imdbID))
            return try await http.decoded([TvmazeEpisode].self, for: episodesRequest(showID: show.id))
        } catch DataError.notFound {
            unknownShows.withLock { _ = $0.insert(imdbID) }
            return nil
        } catch {
            logger.error("TVmaze lookup failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func lookupRequest(imdbID: String) -> APIRequest {
        let items = [URLQueryItem(name: TvmazeAPI.imdbParam, value: imdbID)]
        return APIRequest(
            url: baseURL.appending(path: TvmazeAPI.lookupPath).appending(queryItems: items),
            cacheKey: [TvmazeAPI.cachePrefix, TvmazeAPI.lookupPath, imdbID].joined(separator: NetworkConstants.cacheKeySeparator),
            timeToLive: NetworkConstants.TimeToLive.tvmazeShowID
        )
    }

    private func episodesRequest(showID: Int) -> APIRequest {
        let path = TvmazeAPI.episodesPath(showID)
        return APIRequest(
            url: baseURL.appending(path: path),
            cacheKey: [TvmazeAPI.cachePrefix, path].joined(separator: NetworkConstants.cacheKeySeparator),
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
    let name: String?
    let airdate: String?
    /// The time it airs, empty for streaming, whose `airstamp` is then only noon standing in for one.
    let airtime: String?
    let airstamp: String?

    var isNumberedRegularEpisode: Bool {
        season > 0 && number != nil
    }

    var entry: (EpisodeKey, EpisodeSchedule.Entry)? {
        guard let number, let airdate, !airdate.isEmpty else { return nil }
        let keepsToATime = airtime.map { !$0.isEmpty } ?? false
        let moment = keepsToATime ? airstamp.flatMap { try? Date($0, strategy: .iso8601) } : nil
        return (EpisodeKey(season: season, episode: number), EpisodeSchedule.Entry(day: airdate, moment: moment, title: name))
    }
}
