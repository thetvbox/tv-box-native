import Foundation
import TVBoxData

/// What Apple Intelligence is told and asked when it retells a show up to where the member left off.
nonisolated enum CatchUpPrompt {
    /// Only the summaries it's given, so nothing past the member's last episode can slip in.
    static let instructions = """
        You help someone remember a TV show before they keep watching it. \
        Use only the show and episode summaries you are given. Never guess or mention anything that happens after the last summary. \
        Write two or three short paragraphs in the second person, warm and plain, under 180 words. \
        Name the main characters and where things stand. Don't use headings, lists, or episode numbers.
        """

    /// The show, then each watched episode oldest first, as "S1 E2 “Title”: summary".
    static func prompt(showName: String, overview: String?, episodes: [TmdbEpisode]) -> String {
        var lines = ["Show: \(showName)"]
        if let overview, !overview.isEmpty { lines.append("About the show: \(overview)") }
        lines.append("Episodes watched, oldest first:")
        lines += episodes.map { episode in
            let summary = episode.overview.flatMap { $0.isEmpty ? nil : $0 } ?? "No summary."
            return "S\(episode.seasonNumber) E\(episode.episodeNumber) “\(episode.name)”: \(summary)"
        }
        return lines.joined(separator: "\n")
    }
}
