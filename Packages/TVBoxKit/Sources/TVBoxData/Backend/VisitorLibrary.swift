import Foundation

/// The library of someone without an account: nothing in it, and nothing saves.
nonisolated struct VisitorLibrary: WatchedBackend, RewatchBackend, ListsBackend, FollowsBackend, SeasonRatingBackend {
    init() {}

    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] { [] }
    func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched] { [] }
    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] { [] }
    func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>] { [] }
    func upsert(_ rows: [EpisodeWatched]) async throws -> [EpisodeWatched] { throw DataError.needsAccount }
    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws { throw DataError.needsAccount }
    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] { [] }
    func fetchShowSummaries(ofMembers memberIDs: [UUID]) async throws -> [ShowWatchSummary] { [] }
    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] { [] }
    func importEpisodes(_ rows: [EpisodeWatched]) async throws -> Int { throw DataError.needsAccount }

    func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] { [] }
    func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] { [] }
    func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch { throw DataError.needsAccount }
    func delete(id: UUID) async throws { throw DataError.needsAccount }

    func fetchLists(userID: UUID) async throws -> [ShowListSummary] { [] }
    func fetchList(id: UUID) async throws -> ShowList? { nil }
    func fetchItems(listID: UUID) async throws -> [ShowListItem] { [] }
    func fetchMembership(userID: UUID, showID: Int) async throws -> Set<UUID> { [] }
    func createList(userID: UUID, name: String) async throws -> ShowList { throw DataError.needsAccount }
    func deleteList(id: UUID) async throws { throw DataError.needsAccount }
    func addShow(_ item: ShowListItem) async throws -> ShowListItem { throw DataError.needsAccount }
    func removeShow(listID: UUID, showID: Int) async throws { throw DataError.needsAccount }
    func reorderShows(listID: UUID, showIDs: [Int]) async throws { throw DataError.needsAccount }

    func fetchFollowing(userID: UUID) async throws -> [Follow] { [] }
    func fetchFollowers(userID: UUID) async throws -> [Follow] { [] }
    func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow] { [] }
    func ask(toFollow memberID: UUID) async throws -> FollowState { throw DataError.needsAccount }
    func unfollow(followerID: UUID, followedID: UUID) async throws { throw DataError.needsAccount }
    func fetchAsked() async throws -> [UUID] { [] }
    func fetchRequests() async throws -> [Member] { [] }
    func takeBackRequest(to memberID: UUID) async throws { throw DataError.needsAccount }
    func answerRequest(from memberID: UUID, accept: Bool) async throws { throw DataError.needsAccount }
    func removeFollower(_ memberID: UUID) async throws { throw DataError.needsAccount }
    func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member] { [] }

    func fetch(userID: UUID, limit: Int) async throws -> [SeasonRating] { [] }
    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<SeasonRating>] { [] }
    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<SeasonRating>] { [] }
    func upsert(_ rating: SeasonRating) async throws -> SeasonRating { throw DataError.needsAccount }
    func delete(userID: UUID, showID: Int, seasonNumber: Int) async throws { throw DataError.needsAccount }
}

/// One kind of per-show row of someone without an account: none, and none to keep.
nonisolated struct VisitorRows<Row: TrackedShowRow>: ShowRowBackend {
    init() {}

    func fetch(userID: UUID, limit: Int) async throws -> [Row] { [] }
    func fetchOne(userID: UUID, showID: Int) async throws -> Row? { nil }
    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>] { [] }
    func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<Row>] { [] }
    func upsert(_ row: Row) async throws -> Row { throw DataError.needsAccount }
    func delete(userID: UUID, showID: Int) async throws { throw DataError.needsAccount }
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
