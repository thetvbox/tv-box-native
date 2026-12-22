import Foundation

/// The names services go by today, for showing; TMDB still carries a few older ones ("Apple TV+", "Max").
public nonisolated enum ServiceName {
    private static let current = [
        "Apple TV+": "Apple TV",
        "Apple TV Plus": "Apple TV",
        "Max": "HBO Max",
        "Amazon Prime Video": "Prime Video",
        "Disney Plus": "Disney+",
        "Paramount Plus": "Paramount+"
    ]

    private static let plans = [
        "Netflix Standard with Ads": "Netflix",
        "Amazon Prime Video with Ads": "Prime Video",
        "Amazon Prime Video Free with Ads": "Prime Video",
        "Peacock Premium": "Peacock",
        "Peacock Premium Plus": "Peacock",
        "Paramount Plus Premium": "Paramount+",
        "Paramount Plus Essential": "Paramount+"
    ]

    /// The services most people subscribe to, in the order they're offered.
    private static let wellKnown = ["Netflix", "Prime Video", "Disney+", "HBO Max", "Hulu", "Apple TV", "Peacock", "Paramount+"]

    /// Shops that rent and sell, and a guide that lists the others, none of which is a service to have.
    private static let shops: Set<String> = [
        "Amazon Video", "Apple TV Store", "Google Play Movies", "YouTube", "Fandango At Home", "Microsoft Store"
    ]
    private static let guidePrefix = "JustWatch"

    /// The name people call the service by, without which of its plans TMDB means.
    public static func short(_ name: String) -> String {
        plans[name] ?? display(name)
    }

    /// Services by name, the well-known ones first and in the order they're offered, then the rest alphabetically.
    public static func ordered(_ names: some Sequence<String>) -> [String] {
        let offered = Set(names)
        return wellKnown.filter(offered.contains)
            + offered.subtracting(wellKnown).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// The services worth offering from TMDB's list for a region, each once: the well-known ones, then the rest in TMDB's order.
    public static func leading(_ services: [TmdbProviderListItem], limit: Int) -> [TmdbProviderListItem] {
        var seen = Set<String>()
        let offered = services.filter { service in
            let name = short(service.providerName)
            guard !shops.contains(name), !name.hasPrefix(guidePrefix) else { return false }
            guard !ProviderRules.isLowSignal(service.providerName) else { return false }
            return seen.insert(name).inserted
        }
        let known = wellKnown.compactMap { name in offered.first { short($0.providerName) == name } }
        let others = offered.filter { !wellKnown.contains(short($0.providerName)) }
        return Array((known + others).prefix(limit))
    }

    /// The service's current name, or the name as given when it hasn't changed.
    public static func display(_ name: String) -> String {
        current[name] ?? name
    }
}
