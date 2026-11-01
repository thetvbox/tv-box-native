import Foundation

/// Reads and records the TMDB seasons that streamers split into several seasons.
public nonisolated protocol SeasonSplitBackend: Sendable {
    func fetch(showID: Int) async throws -> [SeasonSplit]
    func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]]
    func record(showID: Int, splits: [SeasonSplit]) async throws
}
