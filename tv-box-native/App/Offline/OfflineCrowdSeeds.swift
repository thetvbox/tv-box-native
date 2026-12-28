import Foundation
import TVBoxData

/// What Linus and Katherine are watching with `-uitest-crowd`, when they're followed too and Watching Now has more than fits.
nonisolated enum OfflineCrowdSeeds {
    private typealias Show = OfflineConstants.Watching
    private typealias Crowd = OfflineConstants.Crowd
    private typealias Person = OfflineConstants.People

    static func watched(now: Date) -> [EpisodeWatched] {
        [
            WatchRun(person: Person.linus, show: Show.slowHorses, name: "Slow Horses", total: Crowd.slowHorsesEpisodes,
                     watched: Crowd.slowHorsesWatched, hoursAgo: Crowd.slowHorsesHoursAgo),
            WatchRun(person: Person.katherine, show: Show.severance, name: "Severance", total: Show.severanceTotalEpisodes,
                     watched: Crowd.severanceWatched, hoursAgo: Crowd.severanceHoursAgo)
        ].flatMap { $0.episodes(now: now) }
    }

    /// Everyone past Grace whom you follow.
    static let followed = [Person.ada, Person.linus, Person.katherine]
}
