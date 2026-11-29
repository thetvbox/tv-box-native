import SwiftUI
import TVBoxData
import TVBoxHome

/// Where a show in progress stands, in words for VoiceOver: its next episode, when that airs, or that it's caught up.
enum UpNextStatusLine {
    /// The card's state in full words for VoiceOver, saying first when the episode is new.
    static func spoken(_ card: UpNextCard) -> Text {
        let status: Text = switch card.status {
        case .ready(let episode, _):
            EpisodeLine.spoken(episode)
        case .airs(let episode, let day):
            Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), \(airs(day))")
        case .caughtUp:
            Text("All Caught Up")
        case nil where card.failedToLoad:
            Text("Couldn't load its episodes")
        case nil:
            Text("Loading")
        }
        return card.hasNewEpisode ? Text("\(card.name), New Episode, \(status)") : Text("\(card.name), \(status)")
    }

    /// "airs Friday", or "coming soon" before there's a date.
    private static func airs(_ day: Date?) -> Text {
        day.map { Text("airs \(AirDay(day: $0).text)") } ?? Text("coming soon")
    }
}
