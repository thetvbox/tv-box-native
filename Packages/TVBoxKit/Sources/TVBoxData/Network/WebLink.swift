import Foundation

/// Pages in the TV Box web app, for sharing and Handoff.
public nonisolated enum WebLink {
    static let showBase = "https://thetvbox.github.io/#/show/"

    /// A show's page in the web app.
    public static func show(_ showID: Int) -> URL? {
        URL(string: showBase + String(showID))
    }
}
