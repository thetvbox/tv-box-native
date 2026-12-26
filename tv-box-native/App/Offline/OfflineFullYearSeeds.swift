import Foundation
import TVBoxData

/// The `-uitest-full-year` history: a finished show in most months of the last year, so the App Store's Watch Time has a skyline.
nonisolated enum OfflineFullYearSeeds {
    private typealias FullYear = OfflineConstants.FullYear

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        guard let url = Bundle.main.url(forResource: FullYear.file, withExtension: FullYear.fileExtension),
              let lines = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return lines.split(separator: "\n").flatMap { line -> [EpisodeWatched] in
            var fields = line.split(separator: ",").map(String.init)[...]
            guard let show = fields.popFirst().flatMap(Int.init), let name = fields.popFirst(),
                  let episodes = fields.popFirst().flatMap(Int.init), let minutes = fields.popFirst().flatMap(Int.init),
                  let daysAgo = fields.popFirst().flatMap(Int.init) else { return [] }
            return WatchRun(
                person: userID, show: show, name: name, total: episodes, watched: episodes,
                hoursAgo: Double(daysAgo) * OfflineConstants.hoursPerDay, minutes: minutes
            )
            .episodes(now: now)
        }
    }
}
