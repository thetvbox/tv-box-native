import Foundation
import TVBoxData

/// An episode of a show the member is watching that airs today or later, whether or not it's the next one they'll watch.
public nonisolated struct UpcomingEpisode: Identifiable, Equatable, Sendable {
    public let showID: Int
    public let showName: String
    public let episode: TmdbEpisode
    /// The last of its season out the same day, which is itself unless several come out at once.
    public let lastNumber: Int
    public let day: Date
    public let occasion: SeasonOccasion?
    /// Episodes before it that the member hasn't watched.
    public let episodesBefore: Int
    /// Where the new episodes come out, once that's known; older seasons can be somewhere else.
    public let provider: ResolvedProvider?

    public var id: Int { showID }
}

/// What makes a day's episodes more than another week of the season.
public nonisolated enum SeasonOccasion: Equatable, Sendable {
    case premiere, finale, wholeSeason

    init?(first: Int, last: Int, in season: TmdbSeasonDetail) {
        let end = season.episodes.max { $0.episodeNumber < $1.episodeNumber }
        let begins = first == season.episodes.map(\.episodeNumber).min()
        let ends = end?.episodeNumber == last && end?.isFinale == true
        switch (begins, ends) {
        case (true, true): self = first == last ? .premiere : .wholeSeason
        case (true, false): self = .premiere
        case (false, true): self = .finale
        case (false, false): return nil
        }
    }
}

/// A day with something airing, and every show that has it.
public nonisolated struct AiringDay: Identifiable, Equatable, Sendable {
    public let day: Date
    public let episodes: [UpcomingEpisode]

    public var id: Date { day }
}
