import Foundation
import TVBoxCore

/// The names a member can give, each optional: without any, their username stands in.
public nonisolated struct ProfileNames: Equatable, Sendable {
    public static let none = ProfileNames(first: nil, last: nil)

    public let first: String?
    public let last: String?
    public let display: String?

    /// Trims each name and cuts it off at its limit; a blank one counts as not given.
    public init(first: String?, last: String?, display: String? = nil) {
        self.first = Self.given(first, limit: OnboardingConstants.maxNameLength)
        self.last = Self.given(last, limit: OnboardingConstants.maxNameLength)
        self.display = Self.given(display, limit: OnboardingConstants.maxDisplayNameLength)
    }

    /// "Ada Lovelace", either name alone, or nil without both.
    public var full: String? {
        let names = [first, last].compactMap(\.self)
        return names.isEmpty ? nil : names.joined(separator: " ")
    }

    private static func given(_ name: String?, limit: Int) -> String? {
        let name = name?.trimmed(to: limit) ?? ""
        return name.isEmpty ? nil : name
    }
}
