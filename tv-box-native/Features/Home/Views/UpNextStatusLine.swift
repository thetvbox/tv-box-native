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

#Preview {
    @Previewable @State var model = PreviewSamples.home
    VStack(alignment: .leading) {
        ForEach(model.cards) { card in
            UpNextStatusLine(card: card)
        }
    }
    .task { await model.load() }
}
