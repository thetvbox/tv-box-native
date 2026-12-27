import Foundation

/// What members share, for someone without an account: nobody to find, nothing said about anyone, and nothing to change.
public nonisolated struct VisitorShared: MembersBackend, PopularShowsBackend, PrivacyBackend, MemberSafetyBackend, ReactionsBackend {
    public init() {}

    public func fetchAll() async throws -> [Member] { [] }
    public func find(_ query: String) async throws -> [Member] { [] }
    public func fetchCard(username: String) async throws -> MemberCard? { nil }

    public func fetchPopular() async throws -> [PopularShow] { [] }

    public func fetch(userID: UUID) async throws -> MemberPrivacy { MemberPrivacy() }
    public func save(_ privacy: MemberPrivacy, userID: UUID) async throws { throw DataError.needsAccount }

    public func fetchBlocked(by userID: UUID) async throws -> [UUID] { [] }
    public func block(_ memberID: UUID, by userID: UUID) async throws { throw DataError.needsAccount }
    public func unblock(_ memberID: UUID, by userID: UUID) async throws { throw DataError.needsAccount }
    public func report(_ memberID: UUID, reason: MemberReportReason, details: String?) async throws { throw DataError.needsAccount }

    public func fetchAll(limit: Int) async throws -> [ActivityReaction] { [] }
    public func react(_ reaction: ActivityReaction) async throws { throw DataError.needsAccount }
    public func removeReaction(on target: ReactionTarget, userID: UUID) async throws { throw DataError.needsAccount }
}

extension VisitorShared: GroupChangesBackend, StreamingOverrideBackend {
    /// Nobody's changes, ending at once.
    public func changes() -> AsyncStream<Void> {
        AsyncStream { $0.finish() }
    }

    public func fetch(showID: Int) async throws -> StreamingOverride? { nil }
    public func fetch(showIDs: [Int]) async throws -> [Int: StreamingOverride] { [:] }
    public func set(showID: Int, provider: ProviderChoice, memberID: UUID) async throws -> StreamingOverride {
        throw DataError.needsAccount
    }

    public func clear(showID: Int) async throws { throw DataError.needsAccount }
}

/// Reads split seasons as members do, and leaves recording new ones to them.
public nonisolated struct VisitorSeasonSplits: SeasonSplitBackend {
    private let splits: any SeasonSplitBackend

    public init(reading splits: any SeasonSplitBackend) {
        self.splits = splits
    }

    public func fetch(showID: Int) async throws -> [SeasonSplit] { try await splits.fetch(showID: showID) }
    public func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]] { try await splits.fetch(showIDs: showIDs) }
    public func record(showID: Int, splits: [SeasonSplit]) async throws {}
}
