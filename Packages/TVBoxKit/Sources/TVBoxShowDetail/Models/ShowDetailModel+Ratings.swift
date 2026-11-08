import Foundation
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// Rates the show, or clears the rating with an undo.
    public func rate(_ rating: Double?) async {
        guard let show else { return }
        if let rating {
            let row = ShowRating.draft(userID: user.id, show: show.ref, rating: rating, at: services.now())
            report(await library.ratings.save(row), library.ratings.errorMessage)
        } else {
            let message = String(localized: "Rating removed", bundle: .module)
            report(await library.ratings.remove(showID: showID, undoMessage: message), library.ratings.errorMessage)
        }
    }

    /// Rates a season, or clears its rating, putting the old rating back if saving fails.
    public func rateSeason(_ number: Int, rating: Double?) async {
        guard let show else { return }
        let previous = seasonRatings[number]
        let name = realSeasons.first { $0.seasonNumber == number }?.name
        let season = SeasonRef(number: number, name: name)
        let draft = rating.map { SeasonRating.draft(userID: user.id, show: show.ref, season: season, rating: $0, at: services.now()) }
        seasonRatings[number] = draft
        do {
            if let draft {
                seasonRatings[number] = try await services.seasonRatings.upsert(draft)
            } else {
                try await services.seasonRatings.delete(userID: user.id, showID: showID, seasonNumber: number)
            }
        } catch {
            seasonRatings[number] = previous
            errorMessage = DataError.message(for: error)
        }
    }
}
