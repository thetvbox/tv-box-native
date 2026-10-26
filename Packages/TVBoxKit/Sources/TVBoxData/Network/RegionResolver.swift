import Foundation

/// Picks the two-letter region used to look up streaming availability.
public nonisolated enum RegionResolver {
    private static let regionLength = 2

    public static func current(locale: Locale = .current) -> String {
        guard let identifier = locale.region?.identifier, isTwoLetterCode(identifier) else { return TmdbAPI.defaultRegion }
        return identifier
    }

    private static func isTwoLetterCode(_ identifier: String) -> Bool {
        identifier.count == regionLength && identifier.allSatisfy { $0.isASCII && $0.isLetter }
    }
}
