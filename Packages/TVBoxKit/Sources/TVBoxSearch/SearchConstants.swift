import Foundation

/// Timing, limits, and storage keys of Search.
public nonisolated enum SearchConstants {
    static let typingPauseMilliseconds = 350
    public static let typingPause: Duration = .milliseconds(typingPauseMilliseconds)
    static let recentLimit = 8
    static let popularPlatformLimit = 8
    static let recentsKeyPrefix = "tvbox.search.recent."
}
