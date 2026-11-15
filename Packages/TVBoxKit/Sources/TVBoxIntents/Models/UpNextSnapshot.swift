import Foundation

/// What the widgets show: the member's waiting episodes, most recently watched show first, as of a moment.
public struct UpNextSnapshot: Codable, Equatable, Sendable {
    public let episodes: [WaitingEpisode]
    public let isSignedIn: Bool
    public let updated: Date

    public init(episodes: [WaitingEpisode], isSignedIn: Bool, updated: Date) {
        self.episodes = episodes
        self.isSignedIn = isSignedIn
        self.updated = updated
    }

    /// Before the app has written anything, the widgets invite the member to open it.
    public static let empty = UpNextSnapshot(episodes: [], isSignedIn: false, updated: .distantPast)
}
