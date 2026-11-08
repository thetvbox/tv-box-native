import Foundation
import Observation

/// The member's last few searches on this device, newest first.
@MainActor
@Observable
public final class RecentSearches {
    public private(set) var queries: [String]

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let key: String

    public init(defaults: UserDefaults = .standard, userID: UUID) {
        self.defaults = defaults
        key = SearchConstants.recentsKeyPrefix + userID.uuidString
        queries = defaults.stringArray(forKey: key) ?? []
    }

    /// Puts a search at the top, once, keeping only the latest few.
    public func remember(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let others = queries.filter { $0.localizedCaseInsensitiveCompare(trimmed) != .orderedSame }
        queries = Array(([trimmed] + others).prefix(SearchConstants.recentLimit))
        defaults.set(queries, forKey: key)
    }

    public func clear() {
        queries = []
        defaults.removeObject(forKey: key)
    }
}
