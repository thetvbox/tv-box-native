import Foundation
import TVBoxCore
import TVBoxData

/// The group's ratings of shows and seasons for UI tests, kept together as one member's screens and the group's read the same ones.
struct OfflineRatings {
    let shows: OfflineShowRowBackend<ShowRating>
    let seasons: OfflineSeasonRatingBackend

    init(seeded: Bool, now: Date, faults: OfflineFaults) {
        let usernames = OfflineSocialSeeds.usernames
        shows = OfflineShowRowBackend<ShowRating>(
            rows: seeded ? OfflineSeeds.ratings(userID: AppUser.sample().id, now: now) + Self.group(now: now) : [],
            usernames: usernames,
            faults: faults
        )
        seasons = OfflineSeasonRatingBackend(
            rows: seeded ? OfflineGroupSeeds.seasonRatings(now: now) : [], usernames: usernames, faults: faults
        )
    }

    /// The group's ratings, with the long histories the performance tests ask for.
    private static func group(now: Date) -> [ShowRating] {
        let asked = ProcessInfo.processInfo.arguments
        return OfflineGroupSeeds.ratings(now: now)
            + (asked.contains(OfflineConstants.Heavy.argument) ? OfflineHeavySeeds.ratings(now: now) : [])
            + (asked.contains(OfflineConstants.Heavy.mineArgument) ? OfflineHeavySeeds.ratings(AppUser.sample().id, now: now) : [])
    }
}
