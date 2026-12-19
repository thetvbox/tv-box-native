import Foundation

/// Where the app and its widgets share what's up next, and the names the system knows them by.
public enum IntentsConstants {
    /// The App Group the app and its widget extension share.
    public static let appGroup = "group.com.thetvbox.ios"
    public static let continueWatchingKind = "com.thetvbox.ios.continue-watching"
    public static let logNextControlKind = "com.thetvbox.ios.log-next-episode"
    static let snapshotFile = "up-next.json"
    static let postersFolder = "Posters"
    static let posterExtension = "jpg"
    /// How many shows the widgets can show at once; the large Home Screen widget fits this many rows.
    static let glanceLimit = 6
    /// How many waiting episodes Siri reads out and shows.
    static let spokenLimit = 3
    static let logSubsystem = "com.thetvbox.ios.intents"
    static let logCategory = "glance"
    static let okStatus = 200
    static let minutesPerHour = 60
}
