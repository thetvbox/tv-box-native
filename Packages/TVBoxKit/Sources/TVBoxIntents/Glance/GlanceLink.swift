import Foundation

/// The links a widget opens the app with, such as `tvbox://show?id=95396&name=Severance`.
public enum GlanceLink {
    static let scheme = "tvbox"
    static let showHost = "show"
    static let idItem = "id"
    static let nameItem = "name"
    static let posterItem = "poster"

    /// A link that opens a show's page.
    public static func url(for show: ShowEntity) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = showHost
        components.queryItems = [
            URLQueryItem(name: idItem, value: String(show.id)),
            URLQueryItem(name: nameItem, value: show.name),
            URLQueryItem(name: posterItem, value: show.posterPath)
        ]
        return components.url
    }

    /// The show a link opens, or nil when it isn't a show link.
    public static func show(from url: URL) -> ShowEntity? {
        guard url.scheme == scheme, url.host() == showHost,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let id = items.first(where: { $0.name == idItem })?.value.flatMap(Int.init),
              let name = items.first(where: { $0.name == nameItem })?.value
        else { return nil }
        return ShowEntity(id: id, name: name, posterPath: items.first { $0.name == posterItem }?.value)
    }
}
