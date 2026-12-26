import Foundation

/// What to say when a save or sign-in fails because the phone can't get online.
public nonisolated enum OfflineMessage {
    private static let codes: Set<URLError.Code> = [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost]

    /// The sentence to show, or nil when the connection isn't the problem.
    public static func text(for error: any Error) -> String? {
        guard let code = (error as? URLError)?.code, codes.contains(code) else { return nil }
        return String(localized: "You're offline. Check your connection and try again.", bundle: .module)
    }
}
