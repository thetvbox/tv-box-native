import Foundation

/// Picks the two-letter region used to look up streaming availability.
public nonisolated enum RegionResolver {
    public static func current(locale: Locale = .current) -> String {
        locale.region?.identifier ?? TmdbAPI.defaultRegion
    }
}
