import Foundation

/// The provider shown as a show's streaming badge.
public nonisolated struct ResolvedProvider: Equatable, Sendable {
    public let name: String
    public let logoPath: String?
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
    private var cache: [CacheKey: ProviderResolution] = [:]
    private var invalidations: [Int: Int] = [:]

    public init(tmdb: any TmdbService, overrides: any StreamingOverrideBackend) {
        self.tmdb = tmdb
        self.overrides = overrides
    }

    /// One badge-worthy provider per show.
    public func platforms(for showIDs: [Int], region: String) async -> [Int: ResolvedProvider] {
        await resolve(showIDs, region: region)
        return Dictionary(uniqueKeysWithValues: Set(showIDs).compactMap { id in
            cache[CacheKey(showID: id, region: region)]?.best.map { (id, $0) }
        })
    }

    /// Every provider each show streams on, for "is this on Netflix" filtering.
    public func platformNames(for showIDs: [Int], region: String) async -> [Int: Set<String>] {
        await resolve(showIDs, region: region)
        return Dictionary(uniqueKeysWithValues: Set(showIDs).map { ($0, cache[CacheKey(showID: $0, region: region)]?.names ?? []) })
    }

    /// Forgets every cached answer for a show, in all regions.
    public func invalidate(showID: Int) {
        invalidations[showID, default: 0] += 1
        cache = cache.filter { $0.key.showID != showID }
    }

    private func resolve(_ showIDs: [Int], region: String) async {
        let missing = Set(showIDs).filter { cache[CacheKey(showID: $0, region: region)] == nil }
        guard !missing.isEmpty else { return }

        let generations = invalidations
        let found = (try? await overrides.fetch(showIDs: Array(missing))) ?? [:]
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
        for (id, resolution) in resolved where invalidations[id, default: 0] == generations[id, default: 0] {
            cache[CacheKey(showID: id, region: region)] = resolution
        }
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

private nonisolated struct CacheKey: Hashable, Sendable {
    let showID: Int
    let region: String
}
