import Foundation

/// A failure to load data from an external service, with a message that is safe to show.
public nonisolated enum DataError: LocalizedError, Equatable {
    case notConfigured
    case notFound
    case requestFailed(status: Int)
    case invalidResponse
    case unreadableResponse

    /// A message safe to show for any failure, including ones thrown by the network and the database client.
    public static func message(for error: any Error) -> String {
        if let dataError = error as? DataError, let description = dataError.errorDescription { return description }
        if error is URLError { return String(localized: "You appear to be offline. Try again.", bundle: .module) }
        return String(localized: "Something went wrong. Try again.", bundle: .module)
    }

    /// True when the work was called off, by a task's cancellation or a cancelled request, rather than failing.
    public static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }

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
