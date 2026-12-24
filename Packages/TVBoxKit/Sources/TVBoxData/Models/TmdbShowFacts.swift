import Foundation

/// What a show's summary leaves out: its themes, where it streams, how it's made, and who made it.
public nonisolated struct TmdbShowFacts: Decodable, Equatable, Sendable {
    public let status: String?
    public let type: String?
    public let creators: [TmdbPerson]
    public let keywordIDs: Set<Int>
    /// What happens in it, in TMDB's summary and keywords, for checking a description against.
    public let story: String
    /// Minutes an episode runs, when TMDB knows.
    public let runtime: Int?
    private let regions: [String: TmdbWatchProviderRegion]

    enum CodingKeys: String, CodingKey {
        case status, type, keywords, overview
        case creators = "created_by"
        case runtimes = "episode_run_time"
        case latest = "last_episode_to_air"
        case providers = "watch/providers"
    }

    private struct Keywords: Decodable { let results: [TmdbKeyword] }
    private struct Providers: Decodable { let results: [String: TmdbWatchProviderRegion] }
    private struct Episode: Decodable { let runtime: Int? }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        status = try values.decodeIfPresent(String.self, forKey: .status)
        type = try values.decodeIfPresent(String.self, forKey: .type)
        creators = try values.decodeIfPresent([TmdbPerson].self, forKey: .creators) ?? []
        let keywords = try values.decodeIfPresent(Keywords.self, forKey: .keywords)?.results ?? []
        keywordIDs = Set(keywords.map(\.id))
        story = ([try values.decodeIfPresent(String.self, forKey: .overview) ?? ""] + keywords.map(\.name)).joined(separator: " ")
        let usual = try values.decodeIfPresent([Int].self, forKey: .runtimes)?.first
        runtime = try usual ?? values.decodeIfPresent(Episode.self, forKey: .latest)?.runtime
        regions = try values.decodeIfPresent(Providers.self, forKey: .providers)?.results ?? [:]
    }

    /// The services it streams on in a region without paying for it by itself.
    public func providerIDs(in region: String) -> Set<Int> {
        let offers = regions[region]
        return Set([offers?.flatrate, offers?.free, offers?.ads].compactMap(\.self).flatMap(\.self).map(\.providerID))
    }

    public var hasEnded: Bool { status.map(TmdbAPI.endedNames.contains) ?? false }

    public var isMiniseries: Bool { type == TmdbAPI.miniseriesName }
}

public nonisolated extension ShowQuery {
    /// Whether a show fits the parts of the query its summary can't answer.
    func allows(_ facts: TmdbShowFacts) -> Bool {
        guard keywordGroups.allSatisfy({ !facts.keywordIDs.isDisjoint(with: $0) }),
              facts.keywordIDs.isDisjoint(with: excludedKeywordIDs) else { return false }
        if !providerIDs.isEmpty, facts.providerIDs(in: region ?? TmdbAPI.defaultRegion).isDisjoint(with: providerIDs) { return false }
        if let longestEpisode, facts.runtime ?? .max > longestEpisode { return false }
        return (!endedOnly || facts.hasEnded) && (!miniseriesOnly || facts.isMiniseries)
    }
}
