import AppIntents
import Foundation

/// What Siri, Shortcuts, Spotlight, and the widgets ask of the signed-in member's library; the app provides it on the main actor.
public protocol WatchNextService: Sendable {
    /// Episodes out and waiting, the most recently watched show first.
    @MainActor func upNext() async throws -> [WaitingEpisode]

    /// Every show the member is tracking, for picking one by name.
    @MainActor func trackedShows() async throws -> [ShowEntity]

    /// Marks a show's waiting episode watched and says what comes after it.
    @MainActor func markNextWatched(_ show: ShowEntity) async throws -> MarkedEpisode

    /// Marks one episode of a show watched by its season and number.
    @MainActor func markWatched(_ show: ShowEntity, season: Int, number: Int) async throws -> MarkedEpisode

    /// Opens Show Detail for a show in the app.
    @MainActor func open(_ show: ShowEntity) async

    /// Any show by its TMDB id, tracked or not, such as the one on screen.
    @MainActor func show(id: Int) async throws -> ShowEntity?

    /// Saves a show to the watchlist; false when it was there already.
    @MainActor func addToWatchlist(_ show: ShowEntity) async throws -> Bool

    /// Episodes and minutes the member watched in a period.
    @MainActor func watchTime(_ period: WatchTimePeriod) async throws -> WatchTimeSummary
}

/// An episode just marked watched, and the one now waiting after it, if any.
public struct MarkedEpisode: Equatable, Sendable {
    public let showName: String
    public let season: Int
    public let number: Int
    public let next: WaitingEpisode?

    public init(showName: String, season: Int, number: Int, next: WaitingEpisode?) {
        self.showName = showName
        self.season = season
        self.number = number
        self.next = next
    }
}

extension MarkedEpisode {
    /// What Siri says once it's done, and what comes next.
    var summary: LocalizedStringResource {
        guard let next else {
            return LocalizedStringResource(
                "Marked \(showName) S\(season) E\(number) watched. You're caught up.",
                bundle: IntentsText.bundle
            )
        }
        return LocalizedStringResource(
            "Marked \(showName) S\(season) E\(number) watched. Next up is S\(next.season) E\(next.number).",
            bundle: IntentsText.bundle
        )
    }

    /// The same in full words for Siri to say, since "S2 E5" is read out letter by letter.
    var spokenSummary: LocalizedStringResource {
        guard let next else {
            return LocalizedStringResource(
                "Marked \(showName) season \(season), episode \(number) watched. You're caught up.",
                bundle: IntentsText.bundle
            )
        }
        return LocalizedStringResource(
            "Marked \(showName) season \(season), episode \(number) watched. Next up is season \(next.season), episode \(next.number).",
            bundle: IntentsText.bundle
        )
    }

    /// Siri says the full words and shows the short codes.
    var dialog: IntentDialog {
        IntentDialog(full: spokenSummary, supporting: summary)
    }
}
