import Foundation

public extension String {
    /// The text without the spaces and line breaks around it.
    nonisolated var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Trimmed and cut off at the limit, so a stored name never exceeds it.
    nonisolated func trimmed(to limit: Int) -> String {
        String(trimmed.prefix(limit)).trimmed
    }
}
