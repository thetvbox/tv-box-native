import Foundation

/// Storage keys of the app shell.
public nonisolated enum ShellConstants {
    static let appearanceKey = "tvbox.appearance"
    public static let whatsNewKey = "tvbox.whatsNewSeen"
    static let hideSpoilersKey = "tvbox.hideSpoilers"
    static let reportOnShakeKey = "tvbox.reportOnShake"
    static let ageConfirmedKey = "tvbox.ageConfirmed"

    /// What asking for a rating waits for, and where it keeps count.
    public enum Rating {
        public static let firstUseKey = "tvbox.rating.firstUse"
        public static let finishedKey = "tvbox.rating.finished"
        static let versionKey = "tvbox.rating.version"
        static let askedKey = "tvbox.rating.asked"
        public static let finishedShows = 3
        /// A week of use before the first ask.
        static let settlingIn: TimeInterval = 604_800
        /// About four months between asks.
        static let betweenAsks: TimeInterval = 10_368_000
    }

    public static let appLockKey = "tvbox.appLock"
    public static let uiTestDefaultsSuite = "com.thetvbox.ios.uitest"
}
