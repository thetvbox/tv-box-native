import Foundation
import Observation
import TVBoxData

/// Two members side by side: how well their ratings match, how they rate, what genres they rate, and the shows both rated.
@MainActor
@Observable
public final class CompareModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var comparison: RatingComparison?
    public private(set) var genres: [GenreShare] = []
    /// The genre chart reads TMDB for every sampled show, so it fills in after the rest instead of holding the screen back.
    public private(set) var genresPhase: LoadPhase = .idle

    @ObservationIgnored private let myID: UUID
    @ObservationIgnored private let theirID: UUID
    @ObservationIgnored private let ratings: any ShowRowBackend<ShowRating>
    @ObservationIgnored private let catalog: ShowCatalog
    @ObservationIgnored private var mineRated: [Int] = []
    @ObservationIgnored private var theirsRated: [Int] = []

    public init(myID: UUID, theirID: UUID, ratings: any ShowRowBackend<ShowRating>, catalog: ShowCatalog) {
        self.myID = myID
        self.theirID = theirID
        self.ratings = ratings
        self.catalog = catalog
    }

    /// Comparing someone with themselves says nothing, so the screen won't.
    public var isSelf: Bool {
        myID == theirID
    }

    /// Reads both members' ratings, shows the screen, then reads the genres; a genre read cut short is picked up on the next load.
    public func load() async {
        guard !isSelf else { return }
        if phase == .loaded, genresPhase == .idle { await loadGenres() }
        guard phase.needsLoad else { return }
        phase = .loading
        loadError = nil
        let (myID, theirID, ratings) = (myID, theirID, ratings)
        do {
            async let mine = ratings.fetch(userID: myID, limit: DataLimits.activityFetch)
            async let theirs = ratings.fetch(userID: theirID, limit: DataLimits.activityFetch)
            let (myRatings, theirRatings) = try await (mine, theirs)
            comparison = RatingComparison(mine: myRatings, theirs: theirRatings)
            mineRated = Self.newest(myRatings)
            theirsRated = Self.newest(theirRatings)
        } catch where DataError.isCancellation(error) {
            phase = .idle
            return
        } catch {
            loadError = DataError.message(for: error)
            phase = .failed
            return
        }
        phase = .loaded
        await loadGenres()
    }

    private func loadGenres() async {
        genresPhase = .loading
        let details = await catalog.showDetails(ids: Array(Set(mineRated + theirsRated)))
        guard !Task.isCancelled else {
            genresPhase = .idle
            return
        }
        genres = GenreShare.top(
            mine: mineRated, theirs: theirsRated, genres: details.mapValues(\.genres), count: SocialConstants.comparedGenres
        )
        genresPhase = .loaded
    }

    /// The most recently rated shows, enough to read genres from without asking TMDB about every show ever rated.
    private static func newest(_ ratings: [ShowRating]) -> [Int] {
        ratings.sorted { $0.ratedAt > $1.ratedAt }.prefix(SocialConstants.genreSample).map(\.showID)
    }
}
