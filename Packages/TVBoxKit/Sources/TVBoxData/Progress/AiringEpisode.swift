import Foundation

/// An episode the member hasn't watched, with the show it's from and the day it airs.
public nonisolated struct AiringEpisode: Hashable, Sendable {
    public let show: ShowRef
    public let season: Int
    public let number: Int
    public let day: Date

    public init(show: ShowRef, season: Int, number: Int, day: Date) {
        self.show = show
        self.season = season
        self.number = number
        self.day = day
    }

    public init(show: ShowRef, airing: UpcomingAiring) {
        self.init(show: show, season: airing.episode.seasonNumber, number: airing.episode.episodeNumber, day: airing.day)
    }
}
