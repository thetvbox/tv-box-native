import Foundation

/// The next episode of a season that has not aired yet.
public nonisolated struct NextEpisode: Equatable, Sendable {
    public let seasonNumber: Int
    public let episodeNumber: Int
    public let airDate: String
}

/// Finds a season's next unaired episode, in the app's season numbering, using TMDB episodes and TVmaze's corrected air dates.
public nonisolated final class NextEpisodeResolver: Sendable {
    private let catalog: ShowCatalog
    private let tvmaze: any TvmazeService

    public init(catalog: ShowCatalog, tvmaze: any TvmazeService) {
        self.catalog = catalog
        self.tvmaze = tvmaze
    }

    /// A failed season lookup throws; missing TVmaze corrections only mean TMDB's dates are used.
    public func nextEpisode(showID: Int, seasonNumber: Int, now: Date = .now, calendar: Calendar = .current) async throws -> NextEpisode? {
        async let season = catalog.seasonDetail(showID: showID, seasonNumber: seasonNumber)
        async let detail = try? catalog.showDetail(id: showID)
        let imdbID = await detail?.externalIDs?.imdbID
        let corrected = await tvmaze.correctedAirDates(imdbID: imdbID)

        let episodes = try await season.episodes
        guard let next = AirDates.nextUpcoming(in: episodes, corrected: corrected, now: now, calendar: calendar),
              let airDate = AirDates.effective(for: next, corrected: corrected)
        else { return nil }
        return NextEpisode(seasonNumber: seasonNumber, episodeNumber: next.episodeNumber, airDate: airDate)
    }
}
