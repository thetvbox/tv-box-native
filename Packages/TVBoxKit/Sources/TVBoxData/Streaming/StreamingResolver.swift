import Foundation

/// The provider shown as a show's streaming badge.
public nonisolated struct ResolvedProvider: Hashable, Sendable {
    public let name: String
    public let logoPath: String?
}

/// Where each of some shows streams: the badge-worthy provider and every service's name, from one lookup.
public nonisolated struct StreamingLookup: Equatable, Sendable {
    public let badges: [Int: ResolvedProvider]
    /// The services each show is on, by the names people call them, a service's plans counted as one.
    public let names: [Int: Set<String>]
    /// Each of those services' logos, by name.
    public let logos: [String: String]
}

/// Everything known about where one show streams in a region.
nonisolated struct ProviderResolution: Equatable, Sendable {
    let best: ResolvedProvider?
    let services: [ResolvedProvider]
}

/// Works out where shows stream, letting a manual override win for the badge, and remembers the answers.
public actor StreamingResolver {
    private let tmdb: any TmdbService
    private let overrides: any StreamingOverrideBackend
    private let now: @Sendable () -> Date
    /// Answers by region, then by show, with when each was worked out.
    private var cache: [String: [Int: CachedResolution]] = [:]
    private var invalidations: [Int: Int] = [:]
    /// The member's own choices, read once for every show until one changes or they grow old.
    private var choices: (reading: Task<[Int: StreamingOverride], any Error>, at: Date)?
    /// Goes up when someone else signs in, so an answer on its way for the last member isn't kept.
    private var era = 0

    public init(tmdb: any TmdbService, overrides: any StreamingOverrideBackend, now: @escaping @Sendable () -> Date = { .now }) {
        self.tmdb = tmdb
        self.overrides = overrides
        self.now = now
    }

    /// One badge-worthy provider per show.
    public func platforms(for showIDs: [Int], region: String) async -> [Int: ResolvedProvider] {
        let answers = await resolve(showIDs, region: region)
        return answers.compactMapValues(\.best)
    }

    /// The badge and every provider name for each show, for badges and "is this on Netflix" filtering; unanswered shows are left out.
    public func lookup(_ showIDs: [Int], region: String) async -> StreamingLookup {
        let answers = await resolve(showIDs, region: region)
        let logos = answers.values.flatMap(\.services).compactMap { service in service.logoPath.map { (service.name, $0) } }
        return StreamingLookup(
            badges: answers.compactMapValues(\.best),
            names: answers.mapValues { Set($0.services.map(\.name)) },
            logos: Dictionary(logos.sorted { $0.1 < $1.1 }) { first, _ in first }
        )
    }

    /// Where each show's season comes out: the member's own choice, where it's listed, or where the season before it is.
    public func seasonPlatforms(for seasons: [Int: Int], region: String) async -> [Int: ResolvedProvider] {
        guard !seasons.isEmpty else { return [:] }
        let chosen = await (try? memberChoices()) ?? [:]
        let tmdb = tmdb
        return await boundedResults(for: Array(seasons.keys)) { show in
            if let manual = chosen[show] { return ResolvedProvider(name: manual.providerName, logoPath: manual.providerLogoPath) }
            guard let season = seasons[show] else { return nil }
            for number in [season, season - 1] where number > 0 {
                let listed = try? await tmdb.watchProviders(showID: show, season: number).results[region]
                if let best = ProviderRules.bestFree(in: listed) {
                    return ResolvedProvider(name: best.providerName, logoPath: best.logoPath)
                }
            }
            return nil
        }
    }

    /// Forgets every cached answer for a show, in all regions.
    public func invalidate(showID: Int) {
        invalidations[showID, default: 0] += 1
        choices = nil
        for region in cache.keys { cache[region]?[showID] = nil }
    }

    /// Forgets every answer and choice, as when someone else signs in.
    public func forgetEverything() {
        era += 1
        cache = [:]
        choices = nil
    }

    /// The services the member picked themselves; a read that failed is tried again next time.
    private func memberChoices() async throws -> [Int: StreamingOverride] {
        if let choices, choices.at > oldestKept { return try await choices.reading.value }
        let overrides = overrides
        let reading = Task { try await overrides.fetchChoices() }
        choices = (reading, now())
        do {
            return try await reading.value
        } catch {
            if choices?.reading == reading { choices = nil }
            throw error
        }
    }

    private var oldestKept: Date {
        now().addingTimeInterval(-NetworkConstants.TimeToLive.providers)
    }

    /// The answer for each show that has one, read from the cache or worked out now.
    private func resolve(_ showIDs: [Int], region: String) async -> [Int: ProviderResolution] {
        let wanted = Set(showIDs)
        let oldest = oldestKept
        let fresh = (cache[region] ?? [:]).filter { wanted.contains($0.key) && $0.value.at > oldest }
        let missing = wanted.subtracting(fresh.keys)
        var answers = fresh.mapValues(\.resolution)
        guard !missing.isEmpty else { return answers }

        let (generations, era) = (invalidations, era)
        let read = try? await memberChoices()
        let found = read ?? [:]
        let tmdb = tmdb
        let resolved = await boundedResults(for: Array(missing)) { id in
            try? await Self.resolution(showID: id, region: region, override: found[id], tmdb: tmdb)
        }
        for (id, resolution) in resolved { answers[id] = resolution }
        // Without the member's own choices the answer may be wrong, so it is shown but not kept.
        guard read != nil, era == self.era else { return answers }
        for (id, resolution) in resolved where invalidations[id, default: 0] == generations[id, default: 0] {
            cache[region, default: [:]][id] = CachedResolution(resolution: resolution, at: now())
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
                services: [ResolvedProvider(name: ServiceName.short(manual.providerName), logoPath: manual.providerLogoPath)]
            )
        }
        let regionData = try await tmdb.watchProviders(showID: showID).results[region]
        let best = ProviderRules.bestFree(in: regionData)
        return ProviderResolution(
            best: best.map { ResolvedProvider(name: $0.providerName, logoPath: $0.logoPath) },
            services: ProviderRules.services(in: regionData)
        )
    }
}

/// An answer and when it was worked out, so a group member's correction shows up within the providers' lifetime.
private nonisolated struct CachedResolution: Sendable {
    let resolution: ProviderResolution
    let at: Date
}
