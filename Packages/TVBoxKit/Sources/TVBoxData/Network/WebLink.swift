import Foundation

/// Pages in the TV Box web app, for sharing, Handoff, and opening shared links here.
public nonisolated enum WebLink: Equatable, Sendable {
    /// A page of the web app the app has its own page for.
    case showPage(Int)
    case profilePage(username: String)

    private static let host = "thetvbox.github.io"
    private static let base = "https://\(host)/#"
    private static let showPath = "show"
    private static let profilePath = "u"
    private static let listsPath = "lists"
    /// The kind of page, then which one.
    private static let pageParts = 2

    /// A show's page in the web app.
    public static func show(_ showID: Int) -> URL? {
        URL(string: "\(base)/\(showPath)/\(showID)")
    }

    /// A member's profile in the web app.
    public static func profile(_ username: String) -> URL? {
        URL(string: "\(base)/\(profilePath)/\(username)")
    }

    /// One of a member's lists in the web app.
    public static func list(_ listID: UUID, owner username: String) -> URL? {
        URL(string: "\(base)/\(profilePath)/\(username)/\(listsPath)/\(listID.uuidString)")
    }

    /// Reads a link someone shared; nil for any page only the website has.
    public init?(_ url: URL) {
        guard url.host() == Self.host, let fragment = url.fragment(percentEncoded: false) else { return nil }
        let parts = fragment.split(separator: "/").map(String.init)
        guard parts.count == Self.pageParts else { return nil }
        switch parts[0] {
        case Self.showPath:
            guard let id = Int(parts[1]) else { return nil }
            self = .showPage(id)
        case Self.profilePath:
            self = .profilePage(username: parts[1])
        default:
            return nil
        }
    }
}
