import Foundation

/// SF Symbols and sizes of the app shell.
enum ShellViewConstants {
    static let lockSymbolSize: CGFloat = 56
    /// A name too long for the bar takes two lines, shrinking no further than this.
    static let barTitleLines = 2
    static let barTitleMinimumScale = 0.8
    /// How long the member stays put on Home before being asked for a rating.
    static let ratingPause: Duration = .seconds(ratingPauseSeconds)
    private static let ratingPauseSeconds = 2
    /// How long after the first show or request iOS asks about notifications, so what was just done shows first.
    static let notificationPause: Duration = .seconds(notificationPauseSeconds)
    private static let notificationPauseSeconds = 1
    static let barTitleHeight: CGFloat = 36

    enum Symbol {
        static let home = "house.fill"
        static let activity = "person.2.fill"
        static let profile = "person.crop.circle.fill"
        static let settings = "gearshape"
        static let faceID = "faceid"
        static let touchID = "touchid"
        static let opticID = "opticid"
        static let passcode = "lock.fill"
    }
}
