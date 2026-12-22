import Foundation

/// Picks the provider that best answers "where do I watch this" from TMDB's availability lists.
public nonisolated enum ProviderRules {
    /// Providers deduped across flatrate, rent, and buy lists, in TMDB's display priority order.
    public static func deduped(_ providers: [TmdbWatchProvider]) -> [TmdbWatchProvider] {
        var seen = Set<Int>()
        return providers
            .filter { seen.insert($0.providerID).inserted }
            .sorted { $0.displayPriority < $1.displayPriority }
    }

    /// True for reseller channels, live-TV bundles, and cable-network apps, which say little about where a show lives.
    public static func isLowSignal(_ providerName: String) -> Bool {
        let name = providerName.trimmingCharacters(in: .whitespaces)
        return matches(name, resellerPattern) || matches(name, liveTVPattern) || matches(name, cablePattern)
    }

    /// The first direct provider in priority order, falling back to the top listing.
    private static func pickDirect(_ providers: [TmdbWatchProvider]) -> TmdbWatchProvider? {
        providers.first { !isLowSignal($0.providerName) } ?? providers.first
    }

    /// The single best "free to you" provider: subscription first, then free or ad-supported.
    public static func bestFree(in region: TmdbWatchProviderRegion?) -> TmdbWatchProvider? {
        guard let region else { return nil }
        if let direct = pickDirect(deduped(region.flatrate ?? [])) { return direct }
        return pickDirect(deduped((region.free ?? []) + (region.ads ?? [])))
    }

    /// Every direct subscription or free service a show streams on in a region, each once whatever its plans, in priority order.
    public static func services(in region: TmdbWatchProviderRegion?) -> [ResolvedProvider] {
        guard let region else { return [] }
        var seen = Set<String>()
        return deduped((region.flatrate ?? []) + (region.free ?? []) + (region.ads ?? []))
            .filter { !isLowSignal($0.providerName) }
            .map { ResolvedProvider(name: ServiceName.short($0.providerName), logoPath: $0.logoPath) }
            .filter { seen.insert($0.name).inserted }
    }

    private static func matches(_ name: String, _ pattern: String) -> Bool {
        name.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static let resellerPattern = #"\s(Amazon|Apple TV|Roku Premium|Prime Video|Google Play)\s*Channel$"#

    private static let liveTVPattern =
        #"^(YouTube ?TV|fubo ?TV|Sling ?TV|Philo|DirecTV( Stream)?|Hulu\s*\+?\s*Live ?TV|Vidgo|Frndly ?TV)\b"#

    private static let cablePattern = "^(TBS|TNT|TruTV|USA Network|FX|FXX|Comedy Central|Adult Swim|Bravo|E!|Syfy|Freeform|VH1|MTV2?|"
        + "Nickelodeon|AMC|IFC|Paramount Network|Lifetime|A&E|HGTV|Food Network|Travel Channel|Discovery Channel|TLC|History|"
        + "National Geographic|CNN|MSNBC|Fox News|CBS|NBC|ABC|FOX|The CW)$"
}
