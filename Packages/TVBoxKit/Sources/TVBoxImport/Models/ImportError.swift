import Foundation

/// Why something brought to import gave nothing to import.
public nonisolated enum ImportError: Error, Equatable, Sendable {
    /// No text could be read from it at all.
    case unrecognizedFile
    /// Text was read, but no show TMDB knows was in it.
    case noEpisodes
    /// TMDB couldn't be reached to look its shows up.
    case couldNotReach

    /// What to tell the member, with what to do next.
    public var message: String {
        switch self {
        case .unrecognizedFile:
            String(localized: "TV Box couldn't read anything in that. Try another file or a clearer screenshot.", bundle: .module)
        case .noEpisodes:
            String(localized: "TV Box couldn't find any shows in that. Try another file or screenshot.", bundle: .module)
        case .couldNotReach:
            String(localized: "TV Box couldn't look up the shows in that. Check your connection and try again.", bundle: .module)
        }
    }
}
