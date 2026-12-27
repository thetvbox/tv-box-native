import Foundation
import TVBoxCore

/// A failure to load data from an external service, with a message that is safe to show.
public nonisolated enum DataError: LocalizedError, Equatable {
    case notConfigured
    case notFound
    case requestFailed(status: Int)
    case invalidResponse
    case unreadableResponse
    case needsAccount

    /// A message safe to show for any failure, including ones thrown by the network and the database client.
    public static func message(for error: any Error) -> String {
        if let dataError = error as? DataError, let description = dataError.errorDescription { return description }
        if let urlError = error as? URLError { return message(for: urlError.code) }
        if SupabaseSchema.isObjectionable(error) { return String(localized: "That name isn't allowed. Try another.", bundle: .module) }
        return unknownFailure
    }

    /// The message for a failure nothing more is known about.
    public static var unknownFailure: String {
        String(localized: "Something went wrong. Try again.", bundle: .module)
    }

    /// The message for a change that didn't save when nothing says why.
    public static var unsavedChange: String {
        String(localized: "That didn't save. Try again.", bundle: .module)
    }

    /// Offline only when the connection is the problem; a slow or unreachable server says so instead.
    private static func message(for code: URLError.Code) -> String {
        switch code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            String(localized: "You appear to be offline. Try again.", bundle: .module)
        case .timedOut:
            String(localized: "The server took too long to answer. Try again.", bundle: .module)
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            String(localized: "The server couldn't be reached. Try again.", bundle: .module)
        default:
            unknownFailure
        }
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
        case .needsAccount: String(localized: "Sign in to do that.", bundle: .module)
        }
    }
}
