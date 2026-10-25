import Foundation

/// A failure to load data from an external service, with a message that is safe to show.
public nonisolated enum DataError: LocalizedError, Equatable {
    case notConfigured
    case notFound
    case requestFailed(status: Int)
    case invalidResponse
    case unreadableResponse

    public var errorDescription: String? {
        switch self {
        case .notConfigured: String(localized: "This feature isn't set up yet.", bundle: .module)
        case .notFound: String(localized: "That item couldn't be found.", bundle: .module)
        case .requestFailed(let status):
            String(localized: "The server couldn't complete the request (\(status)). Try again.", bundle: .module)
        case .invalidResponse: String(localized: "The server sent an unexpected response. Try again.", bundle: .module)
        case .unreadableResponse: String(localized: "The response couldn't be read. Try again.", bundle: .module)
        }
    }
}
