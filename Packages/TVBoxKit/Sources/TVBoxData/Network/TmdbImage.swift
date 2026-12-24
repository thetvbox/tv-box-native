import Foundation

/// Builds image URLs on TMDB's image CDN.
public nonisolated enum TmdbImage {
    public enum Size: String, Sendable {
        case w92, w154, w185, w300, w342, w500, w780, w1280, original
    }

    public static func url(_ path: String?, size: Size) -> URL? {
        path.flatMap { URL(string: "\(TmdbAPI.imageBase)/\(size.rawValue)\($0)") }
    }

    public static func poster(_ path: String?, size: Size = .w342) -> URL? {
        url(path, size: size)
    }

    public static func backdrop(_ path: String?, size: Size = .w1280) -> URL? {
        url(path, size: size)
    }

    public static func still(_ path: String?, size: Size = .w300) -> URL? {
        url(path, size: size)
    }

    public static func portrait(_ path: String?, size: Size = .w185) -> URL? {
        url(path, size: size)
    }

    public static func providerLogo(_ path: String?, size: Size = .w92) -> URL? {
        url(path, size: size)
    }
}
