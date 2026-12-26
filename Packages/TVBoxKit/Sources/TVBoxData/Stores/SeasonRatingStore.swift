import Foundation
import Observation

/// One member's season ratings, with optimistic changes, so a season rated on a show's page counts on Profile at once.
@MainActor
@Observable
public final class SeasonRatingStore: ReadingStore {
    public private(set) var rows: [SeasonRating] = [] {
        didSet {
            revision &+= 1
            byShow = Dictionary(grouping: rows, by: \.showID).mapValues { rows in
                Dictionary(rows.map { ($0.seasonNumber, $0) }) { first, _ in first }
            }
        }
    }
    private var byShow: [Int: [Int: SeasonRating]] = [:]
    /// Goes up whenever the ratings change, so a screen can reuse what it worked out until then.
    public private(set) var revision = 0
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?

    private let backend: any SeasonRatingBackend
    private let userID: UUID
    @ObservationIgnored private var changes = LocalChanges<SeasonKey>()

    public init(backend: any SeasonRatingBackend, userID: UUID) {
        self.backend = backend
        self.userID = userID
    }

    /// The show's rated seasons, by number.
    public func seasons(ofShow showID: Int) -> [Int: SeasonRating] {
        byShow[showID] ?? [:]
    }

    /// Shows ratings kept from last time before anything is read; the next read replaces them.
    func restore(_ kept: [SeasonRating]) {
        guard phase == .idle else { return }
        rows = kept
        phase = .loaded
    }

    /// Reads the ratings, keeping any changed here while the read ran.
    public func load() async {
        let before = changes
        await read {
            let fetched = try await backend.fetch(userID: userID)
            rows = changes.merging(fetched, into: rows, since: before) { SeasonKey(showID: $0.showID, season: $0.seasonNumber) }
        }
    }

    /// Rates a season, or rates it again, putting the old rating back if saving fails.
    @discardableResult
    public func save(_ rating: SeasonRating) async -> Bool {
        await change(showID: rating.showID, season: rating.seasonNumber, to: rating) { [backend] in
            try await backend.upsert(rating)
        }
    }

    /// Clears a season's rating, putting it back if that fails.
    @discardableResult
    public func remove(showID: Int, season: Int) async -> Bool {
        await change(showID: showID, season: season, to: nil) { [backend, userID] in
            try await backend.delete(userID: userID, showID: showID, seasonNumber: season)
            return nil
        }
    }

    private func change(
        showID: Int, season: Int, to rating: SeasonRating?, saving: @Sendable () async throws -> SeasonRating?
    ) async -> Bool {
        let previous = byShow[showID]?[season]
        let key = SeasonKey(showID: showID, season: season)
        errorMessage = nil
        changes.begin(key)
        defer { changes.end(key) }
        place(rating, showID: showID, season: season)
        do {
            place(try await saving(), showID: showID, season: season)
            return true
        } catch {
            place(previous, showID: showID, season: season)
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    private func place(_ rating: SeasonRating?, showID: Int, season: Int) {
        rows = [rating].compactMap { $0 } + rows.filter { $0.showID != showID || $0.seasonNumber != season }
    }
}

/// One season of one show.
private nonisolated struct SeasonKey: Hashable {
    // periphery:ignore - only compared
    let showID: Int
    // periphery:ignore - only compared
    let season: Int
}
