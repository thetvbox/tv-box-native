import Foundation

/// Pages in the TV Box web app, for sharing and Handoff.
public nonisolated enum WebLink {
    static let showBase = "https://thetvbox.github.io/#/show/"
    static let profileBase = "https://thetvbox.github.io/#/u/"
    static let listsPath = "/lists/"

    /// A show's page in the web app.
    public static func show(_ showID: Int) -> URL? {
        URL(string: showBase + String(showID))
    }

    /// A member's profile in the web app.
    public static func profile(_ username: String) -> URL? {
        URL(string: profileBase + username)
    }

    /// One of a member's lists in the web app.
    public static func list(_ listID: UUID, owner username: String) -> URL? {
        URL(string: profileBase + username + listsPath + listID.uuidString)
    }
}
