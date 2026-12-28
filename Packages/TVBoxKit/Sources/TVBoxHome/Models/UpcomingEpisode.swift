import Foundation
import TVBoxData

/// An episode of a show the member is watching that airs today or later, whether or not it's the next one they'll watch.
public nonisolated struct UpcomingEpisode: Identifiable, Equatable, Sendable {
    public let showID: Int
    public let showName: String
    public let episode: TmdbEpisode
    public let day: Date

    public var id: Int { showID }
}
