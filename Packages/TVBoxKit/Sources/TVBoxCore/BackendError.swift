import Foundation

/// A failure reported by the backend with a message that is safe to show.
public nonisolated enum BackendError: LocalizedError, Equatable {
    case server(String)

    public var errorDescription: String? {
        switch self {
        case .server(let message): message
        }
    }
}
