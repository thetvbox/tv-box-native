import Foundation

/// Someone TMDB knows from TV or film, as its people search lists them.
public nonisolated struct TmdbPerson: Decodable, Identifiable, Equatable, Hashable, Sendable {
    public let id: Int
    public let name: String
    public let profilePath: String?
    /// What they're known for doing, in TMDB's words, such as "Acting" or "Directing".
    public let department: String?
    /// How many people rated each of the films and shows they're best known for.
    let knownWork: [TmdbKnownWork]?

    enum CodingKeys: String, CodingKey {
        case id, name
        case profilePath = "profile_path"
        case department = "known_for_department"
        case knownWork = "known_for"
    }

    public init(id: Int, name: String, profilePath: String? = nil, department: String? = nil) {
        self.id = id
        self.name = name
        self.profilePath = profilePath
        self.department = department
        knownWork = nil
    }

    /// Whether they were in something plenty of people have rated, so a passing word isn't taken for a stranger's name.
    public var isWellKnown: Bool {
        (knownWork ?? []).contains { $0.votes ?? 0 >= DataLimits.wellKnownVotes }
    }

    public var isActor: Bool { department == TmdbAPI.actingDepartment }
}

/// A film or show someone is best known for.
nonisolated struct TmdbKnownWork: Decodable, Equatable, Hashable, Sendable {
    let votes: Int?

    enum CodingKeys: String, CodingKey {
        case votes = "vote_count"
    }
}

/// Every show someone was in or worked on.
public nonisolated struct TmdbTVCredits: Decodable, Equatable, Sendable {
    public let cast: [TmdbTVCredit]
    public let crew: [TmdbTVCredit]
}

/// One show from someone's credits, with who they played or what they did on it.
public nonisolated struct TmdbTVCredit: Decodable, Equatable, Sendable {
    public let show: TmdbShowSummary
    public let character: String?
    public let job: String?
    public let episodes: Int
    /// How many people rated the show, which says how well known it is.
    public let votes: Int

    enum CodingKeys: String, CodingKey {
        case character, job
        case episodes = "episode_count"
        case votes = "vote_count"
    }

    public init(from decoder: any Decoder) throws {
        show = try TmdbShowSummary(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        character = try values.decodeIfPresent(String.self, forKey: .character)
        job = try values.decodeIfPresent(String.self, forKey: .job)
        episodes = try values.decodeIfPresent(Int.self, forKey: .episodes) ?? 0
        votes = try values.decodeIfPresent(Int.self, forKey: .votes) ?? 0
    }
}
