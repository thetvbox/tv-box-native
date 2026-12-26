import Foundation

/// What the widgets show: the member's waiting episodes, most recently watched show first.
public struct UpNextSnapshot: Codable, Equatable, Sendable {
    public let episodes: [WaitingEpisode]
    public let isSignedIn: Bool

    public init(episodes: [WaitingEpisode], isSignedIn: Bool) {
        self.episodes = episodes
        self.isSignedIn = isSignedIn
    }

    /// Before the app has written anything, the widgets invite the member to open it.
    public static let empty = UpNextSnapshot(episodes: [], isSignedIn: false)
}
