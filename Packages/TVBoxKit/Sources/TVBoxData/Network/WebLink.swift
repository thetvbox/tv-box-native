import Foundation

/// Pages in the TV Box web app, for sharing, Handoff, and opening shared links here.
public nonisolated enum WebLink: Equatable, Sendable {
    /// A page of the web app the app has its own page for.
    case showPage(Int)
    case profilePage(username: String)

    private static let host = "thetvbox.github.io"
    private static let base = "https://\(host)"
    private static let showPath = "show"
    private static let profilePath = "u"
    private static let listPath = "list"
    private static let listsPath = "lists"
    /// The kind of page, then which one.
    private static let pageParts = 2
    /// The website's own button into the app, since iOS keeps an ordinary link on a page of the same site in the browser.
    private static let appScheme = "tvbox"
    private static let appProfileHost = "profile"
    private static let usernameItem = "username"

    /// A show's page: its path is what Messages reads for a preview, and the part after the # is what the app and website open.
    public static func show(_ showID: Int) -> URL? {
        URL(string: "\(base)/\(showPath)/\(showID)/#/\(showPath)/\(showID)")
    }

    /// A member's profile, whose preview never says whose it is.
    public static func profile(_ username: String) -> URL? {
        URL(string: "\(base)/\(profilePath)/#/\(profilePath)/\(username)")
    }

    /// One of a member's lists in the web app.
    public static func list(_ listID: UUID, owner username: String) -> URL? {
        URL(string: "\(base)/\(listPath)/#/\(profilePath)/\(username)/\(listsPath)/\(listID.uuidString)")
    }

    /// Reads a link someone shared, or the website's button into the app; nil for any page only the website has.
    public init?(_ url: URL) {
        if url.scheme == Self.appScheme {
            guard url.host() == Self.appProfileHost, let username = Self.username(in: url) else { return nil }
            self = .profilePage(username: username)
            return
        }
        guard url.host() == Self.host else { return nil }
        // An app that sends only the path of a show's link still says which show.
        let page = url.fragment(percentEncoded: false) ?? url.path()
        let parts = page.split(separator: "/").map(String.init)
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

    /// The first such link in something copied, which may be a whole message.
    public init?(in text: String) {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let found = detector?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []
        guard let link = found.lazy.compactMap(\.url).compactMap(WebLink.init).first else { return nil }
        self = link
    }

    private static func username(in url: URL) -> String? {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        return items?.first { $0.name == usernameItem }?.value.flatMap { $0.isEmpty ? nil : $0 }
    }
}
