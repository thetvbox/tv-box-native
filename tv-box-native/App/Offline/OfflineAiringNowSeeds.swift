import Foundation
import TVBoxData

/// The `-uitest-airing-now` shows, for the picture of Airing Soon: real ones with an episode on the way, to change for each release.
nonisolated enum OfflineAiringNowSeeds {
    private typealias AiringNow = OfflineConstants.AiringNow

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        guard let url = Bundle.main.url(forResource: AiringNow.file, withExtension: AiringNow.fileExtension),
              let lines = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return lines.split(separator: "\n").flatMap { line -> [EpisodeWatched] in
            var fields = line.split(separator: ",").map(String.init)[...]
            guard let show = fields.popFirst().flatMap(Int.init), let name = fields.popFirst(),
                  let total = fields.popFirst().flatMap(Int.init), let season = fields.popFirst().flatMap(Int.init),
                  let watched = fields.popFirst().flatMap(Int.init) else { return [] }
            return WatchRun(
                person: userID, show: show, name: name, total: total, season: season, watched: watched, hoursAgo: AiringNow.hoursAgo
            )
            .episodes(now: now)
        }
    }
}
