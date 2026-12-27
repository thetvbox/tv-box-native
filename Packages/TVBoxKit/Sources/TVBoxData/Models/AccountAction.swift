import Foundation

/// Something done to a show that needs an account, kept so it can be done once there is one.
public nonisolated enum AccountAction: Equatable, Sendable {
    case start
    case save
    case rate(Double)
    case rateSeason(Int, rating: Double)
    case mark(TmdbEpisode, on: WatchDate)
    case markUpTo(TmdbEpisode)
    case markSeason(Int, on: WatchDate)
    case markAll(on: WatchDate)
    /// Nothing to do by itself, such as opening the lists; signing in just comes back to the show.
    case look
}
