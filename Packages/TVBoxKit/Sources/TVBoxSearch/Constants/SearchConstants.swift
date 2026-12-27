import Foundation

/// Timing, limits, and storage keys of Search.
public nonisolated enum SearchConstants {
    static let typingPauseMilliseconds = 350
    public static let typingPause: Duration = .milliseconds(typingPauseMilliseconds)
    static let recentLimit = 8
    static let logSubsystem = "com.thetvbox.ios.search"
    static let logCategory = "search"
    static let popularPlatformLimit = 8
    /// The fewest shows worth a list of TV Box's own.
    static let fewestPopular = 3
    static let recentsKeyPrefix = "tvbox.search.recent."
    static let tuningKeyPrefix = "tvbox.search.tuning."
}
