import Foundation

/// Numbers, links, and logger names of Show Detail.
public nonisolated enum ShowDetailConstants {
    public static let ratingStep = 0.5
    public static let maximumRating = 5.0
    static let showLinkBase = "https://thetvbox.github.io/#/show/"

    /// A show's page in the web app, for sharing from anywhere in the app.
    public static func shareURL(showID: Int) -> URL? {
        URL(string: showLinkBase + String(showID))
    }
    static let subsystem = "com.thetvbox.ios"
    static let logCategory = "show-detail"
}
