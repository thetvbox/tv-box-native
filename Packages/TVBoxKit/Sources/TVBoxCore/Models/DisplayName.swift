import Foundation

/// The name a person goes by across the app: their display name, then their first name, then their username.
public nonisolated enum DisplayName {
    /// Blank names count as missing, and the one chosen loses any spaces around it.
    public static func choose(display: String?, first: String?, username: String) -> String {
        [display, first].compactMap { $0?.trimmed }.first { !$0.isEmpty } ?? username
    }
}
