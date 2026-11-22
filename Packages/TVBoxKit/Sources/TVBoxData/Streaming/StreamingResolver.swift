import Foundation

/// The provider shown as a show's streaming badge.
public nonisolated struct ResolvedProvider: Equatable, Sendable {
    public let name: String
    public let logoPath: String?
}

/// Where each of some shows streams: the badge-worthy provider and every service's name, from one lookup.
public nonisolated struct StreamingLookup: Equatable, Sendable {
    public let badges: [Int: ResolvedProvider]
    public let names: [Int: Set<String>]
}

/// Everything known about where one show streams in a region.
nonisolated struct ProviderResolution: Equatable, Sendable {
    let best: ResolvedProvider?
    let names: Set<String>
}

/// Works out where shows stream, letting a manual override win for the badge, and remembers the answers.
public actor StreamingResolver {
    private let tmdb: any TmdbService
    private let overrides: any StreamingOverrideBackend
    /// Answers by region, then by show.
    private var cache: [String: [Int: ProviderResolution]] = [:]
    private var invalidations: [Int: Int] = [:]

    public init(tmdb: any TmdbService, overrides: any StreamingOverrideBackend) {
        self.tmdb = tmdb
        self.overrides = overrides
    }

    /// One badge-worthy provider per show.
    public func platforms(for showIDs: [Int], region: String) async -> [Int: ResolvedProvider] {
        let answers = await resolve(showIDs, region: region)
        return answers.compactMapValues(\.best)
    }

    /// The badge and every provider name for each show, for badges and "is this on Netflix" filtering; unanswered shows are left out.
    public func lookup(_ showIDs: [Int], region: String) async -> StreamingLookup {
        let answers = await resolve(showIDs, region: region)
        return StreamingLookup(badges: answers.compactMapValues(\.best), names: answers.mapValues(\.names))
    }

    /// Forgets every cached answer for a show, in all regions.
    public func invalidate(showID: Int) {
        invalidations[showID, default: 0] += 1
        for region in cache.keys { cache[region]?[showID] = nil }
    }

    /// The answer for each show that has one, read from the cache or worked out now.
    private func resolve(_ showIDs: [Int], region: String) async -> [Int: ProviderResolution] {
        let wanted = Set(showIDs)
        let missing = wanted.filter { cache[region]?[$0] == nil }
        let cached = wanted.subtracting(missing).compactMap { id in cache[region]?[id].map { (id, $0) } }
        var answers = Dictionary(uniqueKeysWithValues: cached)
        guard !missing.isEmpty else { return answers }

        let generations = invalidations
        let read = try? await overrides.fetch(showIDs: Array(missing))
        let found = read ?? [:]
        let tmdb = tmdb
        let resolved = await withTaskGroup(of: (Int, ProviderResolution?).self) { group in
            for id in missing {
                let manual = found[id]
                group.addTask { (id, try? await Self.resolution(showID: id, region: region, override: manual, tmdb: tmdb)) }
            }
            var results: [Int: ProviderResolution] = [:]
            for await (id, resolution) in group {
                if let resolution { results[id] = resolution }
            }
            return results
        }
        for (id, resolution) in resolved { answers[id] = resolution }
        // Without the group's overrides the answer may be wrong, so it is shown but not kept.
        guard read != nil else { return answers }
        for (id, resolution) in resolved where invalidations[id, default: 0] == generations[id, default: 0] {
            cache[region, default: [:]][id] = resolution
        }
        return answers
    }

    private static func resolution(
        showID: Int,
        region: String,
        override manual: StreamingOverride?,
        tmdb: any TmdbService
    ) async throws -> ProviderResolution {
        if let manual {
            return ProviderResolution(
                best: ResolvedProvider(name: manual.providerName, logoPath: manual.providerLogoPath),
                names: [manual.providerName]
            )
        }
        let regionData = try await tmdb.watchProviders(showID: showID).results[region]
        let best = ProviderRules.bestFree(in: regionData)
        return ProviderResolution(
            best: best.map { ResolvedProvider(name: $0.providerName, logoPath: $0.logoPath) },
            names: ProviderRules.streamingNames(in: regionData)
        )
    }
}
