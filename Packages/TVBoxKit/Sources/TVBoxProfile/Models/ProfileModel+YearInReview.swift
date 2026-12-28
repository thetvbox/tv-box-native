import Foundation
import TVBoxData
import TVBoxRecap

/// Year in Review from the rows the profile has already read, and when it has its card.
extension ProfileModel {
    /// The latest year with dated activity; nil before anything dated is tracked.
    public var latestActiveYear: Int? {
        // The diary is newest first, so its first entry has the latest date.
        diary.first?.at.map { Calendar.localGregorian.component(.year, from: $0) }
    }

    /// The year Profile's card celebrates in December and January; nil in other months, or when that year has nothing dated.
    public var featuredYear: Int? {
        guard let year = RecapSeason.year(on: today), hasActivity(in: year) else { return nil }
        return year
    }

    /// The year the review opens on from Settings: the one being celebrated, or else the latest with anything in it.
    public var reviewYear: Int? {
        featuredYear ?? latestActiveYear
    }

    /// The review, opened at once on the year given.
    public func yearInReview(opening year: Int? = nil) -> RecapModel {
        let source = RecapSource(
            ratings: library.ratings.rows,
            seasonRatings: library.seasonRatings.rows,
            summaries: library.watched.summaries,
            watched: datedWatched,
            rewatches: library.rewatches.rewatches
        )
        return RecapModel(source: source, opening: year)
    }

    private func hasActivity(in year: Int) -> Bool {
        let calendar = Calendar.localGregorian
        // Newest first, so the search stops at the first entry of that year or an earlier one.
        let latest = diary.lazy.compactMap(\.at).map { calendar.component(.year, from: $0) }.first { $0 <= year }
        return latest == year
    }
}
