import Foundation
import Observation
import TVBoxData

/// A spoiler-free retelling of a show up to the member's last watched episode, written on the device as they watch it appear.
@MainActor
@Observable
public final class CatchUpModel: Identifiable {
    public enum Phase: Equatable {
        case reading
        case writing
        case written
        case failed
    }

    /// Why a retelling didn't happen, so the sheet can say what to do about it.
    public enum Failure: Equatable, Sendable {
        case episodesDidNotLoad
        case nothingWatched
        case writerFailed
    }

    public private(set) var phase: Phase = .reading
    public private(set) var text = ""
    public private(set) var failure: Failure?
    /// The last episode the retelling covers.
    public private(set) var lastEpisode: EpisodeKey?
    public let showName: String
    @ObservationIgnored private let overview: String?
    @ObservationIgnored private let episodes: () async throws -> [TmdbEpisode]
    @ObservationIgnored private let writer: any CatchUpWriter

    public init(showName: String, overview: String?, writer: any CatchUpWriter, episodes: @escaping () async throws -> [TmdbEpisode]) {
        self.showName = showName
        self.overview = overview
        self.writer = writer
        self.episodes = episodes
    }

    /// Reads the watched episodes' summaries, then streams the retelling in; running it again starts afresh.
    public func write() async {
        phase = .reading
        text = ""
        failure = nil
        let watched: [TmdbEpisode]
        do {
            watched = try await episodes()
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            return fail(.episodesDidNotLoad)
        }
        guard let last = watched.last else { return fail(.nothingWatched) }
        do {
            lastEpisode = EpisodeKey(season: last.seasonNumber, episode: last.episodeNumber)
            phase = .writing
            let prompt = CatchUpPrompt.prompt(showName: showName, overview: overview, episodes: watched)
            for try await draft in writer.write(prompt: prompt, instructions: CatchUpPrompt.instructions) {
                text = draft
            }
            if text.isEmpty { fail(.writerFailed) } else { phase = .written }
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            fail(.writerFailed)
        }
    }

    private func fail(_ reason: Failure) {
        failure = reason
        phase = .failed
    }
}
