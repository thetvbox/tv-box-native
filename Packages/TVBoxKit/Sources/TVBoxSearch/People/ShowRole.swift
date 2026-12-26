import Foundation

/// What someone did on a show, said under its poster.
public nonisolated enum ShowRole: Equatable, Sendable {
    /// A part they played, by the character's name.
    case played(String)
    /// On it as themselves, as a host or a contestant is.
    case themselves
    /// Work behind the camera, in TMDB's words, such as "Creator".
    case job(String)

    public var title: String {
        switch self {
        case let .played(character): String(localized: "as \(character)", bundle: .module)
        case .themselves: String(localized: "as themselves", bundle: .module)
        case let .job(name): name
        }
    }
}
