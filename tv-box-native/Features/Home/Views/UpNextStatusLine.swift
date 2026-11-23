import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxHome

/// Where a show in progress stands in one line: its next episode, when that airs, or that it's caught up.
struct UpNextStatusLine: View {
    let card: UpNextCard

    var body: some View {
        switch card.status {
        case .ready(let episode, _):
            EpisodeLine(episode: episode)
        case .airs(let episode, let day?):
            Text("S\(episode.seasonNumber), E\(episode.episodeNumber) · Airs \(AirDay(day: day).text)")
        case .airs(let episode, nil):
            Text("S\(episode.seasonNumber), E\(episode.episodeNumber) · Coming Soon")
        case .caughtUp:
            Text("All Caught Up")
        case nil where card.failedToLoad:
            Label("Couldn't load its episodes", systemImage: HomeViewConstants.Symbol.failed)
        case nil:
            Text(verbatim: "S1, E1 · Loading episode")
                .redacted(reason: .placeholder)
        }
    }

    /// The same line in full words for VoiceOver, saying first when the episode is new.
    static func spoken(_ card: UpNextCard) -> Text {
        let status: Text = switch card.status {
        case .ready(let episode, _):
            EpisodeLine.spoken(episode)
        case .airs(let episode, let day?):
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), airs \(AirDay(day: day).text)")
        case .airs(let episode, nil):
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), coming soon")
        case .caughtUp:
            Text("All Caught Up")
        case nil where card.failedToLoad:
            Text("Couldn't load its episodes")
        case nil:
            Text("Loading")
        }
        return card.hasNewEpisode ? Text("\(card.name), New Episode, \(status)") : Text("\(card.name), \(status)")
    }
}

extension UpNextCard {
    /// How many episodes are left in the season in progress, once its seasons have loaded.
    var episodesLeftInSeason: Int? {
        guard let progress, let season = progress.segments.first(where: { $0.seasonNumber == progress.currentSeasonNumber }) else {
            return nil
        }
        return season.total - season.watched
    }

    /// How much of the whole show is watched, from 0 to 1, once its seasons have loaded.
    var fractionWatched: Double? {
        guard let segments = progress?.segments else { return nil }
        let total = segments.reduce(0) { $0 + $1.total }
        guard total > 0 else { return nil }
        return Double(segments.reduce(0) { $0 + $1.watched }) / Double(total)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.home
    VStack(alignment: .leading) {
        ForEach(model.cards) { card in
            UpNextStatusLine(card: card)
        }
    }
    .task { await model.load() }
}
