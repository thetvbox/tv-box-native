import Foundation

/// The library of someone without an account: nothing in it, and nothing saves.
public nonisolated struct VisitorLibrary: WatchedBackend, RewatchBackend, ListsBackend, FollowsBackend, SeasonRatingBackend {
    public init() {}

    public func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] { [] }
    public func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched] { [] }
    public func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] { [] }
    public func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>] { [] }
    public func upsert(_ rows: [EpisodeWatched]) async throws -> [EpisodeWatched] { throw DataError.needsAccount }
    public func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws { throw DataError.needsAccount }
    public func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] { [] }
    public func fetchShowSummaries(ofMembers memberIDs: [UUID]) async throws -> [ShowWatchSummary] { [] }
    public func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] { [] }
    public func importEpisodes(_ rows: [EpisodeWatched]) async throws -> Int { throw DataError.needsAccount }

    public func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] { [] }
    public func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] { [] }
    public func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch { throw DataError.needsAccount }
    public func delete(id: UUID) async throws { throw DataError.needsAccount }

    public func fetchLists(userID: UUID) async throws -> [ShowListSummary] { [] }
    public func fetchList(id: UUID) async throws -> ShowList? { nil }
    public func fetchItems(listID: UUID) async throws -> [ShowListItem] { [] }
    public func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> { [] }
    public func createList(userID: UUID, name: String) async throws -> ShowList { throw DataError.needsAccount }
    public func deleteList(id: UUID) async throws { throw DataError.needsAccount }
    public func addShow(_ item: ShowListItem) async throws -> ShowListItem { throw DataError.needsAccount }
    public func removeShow(listID: UUID, showID: Int) async throws { throw DataError.needsAccount }
    public func reorderShows(listID: UUID, showIDs: [Int]) async throws { throw DataError.needsAccount }

    public func fetchFollowing(userID: UUID) async throws -> [Follow] { [] }
    public func fetchFollowers(userID: UUID) async throws -> [Follow] { [] }
    public func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow] { [] }
    public func ask(toFollow memberID: UUID) async throws -> FollowState { throw DataError.needsAccount }
    public func unfollow(followerID: UUID, followedID: UUID) async throws { throw DataError.needsAccount }
    public func fetchAsked() async throws -> [UUID] { [] }
    public func fetchRequests() async throws -> [Member] { [] }
    public func takeBackRequest(to memberID: UUID) async throws { throw DataError.needsAccount }
    public func answerRequest(from memberID: UUID, accept: Bool) async throws { throw DataError.needsAccount }
    public func removeFollower(_ memberID: UUID) async throws { throw DataError.needsAccount }
    public func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member] { [] }

    public func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating] { [] }
    public func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>] { [] }
    public func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>] { [] }
    public func upsert(_ rating: SeasonRating) async throws -> SeasonRating { throw DataError.needsAccount }
    public func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws { throw DataError.needsAccount }
}

/// One kind of per-show row of someone without an account: none, and none to keep.
public nonisolated struct VisitorRows<Row: TrackedShowRow>: ShowRowBackend {
    public init() {}

    public func fetch(userID: UUID, limit: Int) async throws -> [Row] { [] }
    public func fetchOne(userID: UUID, showID: Int) async throws -> Row? { nil }
    public func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>] { [] }
    public func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<Row>] { [] }
    public func upsert(_ row: Row) async throws -> Row { throw DataError.needsAccount }
    public func delete(userID: UUID, showID: Int) async throws { throw DataError.needsAccount }
}

public extension LibraryBackends {
    /// The library of someone looking around, which never asks the server for a member's rows.
    static var visitor: LibraryBackends {
        let library = VisitorLibrary()
        return LibraryBackends(
            watched: library, ratings: VisitorRows(), watchlist: VisitorRows(), started: VisitorRows(), dismissed: VisitorRows(),
            dropped: VisitorRows(), rewatches: library, lists: library, follows: library, seasonRatings: library
        )
    }
}
