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

    public private(set) var phase: Phase = .reading
    public private(set) var text = ""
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
        do {
            let watched = try await episodes()
            guard let last = watched.last else { return phase = .failed }
            lastEpisode = EpisodeKey(season: last.seasonNumber, episode: last.episodeNumber)
            phase = .writing
            let prompt = CatchUpPrompt.prompt(showName: showName, overview: overview, episodes: watched)
            for try await draft in writer.write(prompt: prompt, instructions: CatchUpPrompt.instructions) {
                text = draft
            }
            phase = text.isEmpty ? .failed : .written
        } catch {
            phase = .failed
        }
    }
}
