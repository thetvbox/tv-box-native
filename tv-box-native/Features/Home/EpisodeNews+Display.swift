import SwiftUI
import TVBoxData

extension EpisodeNews {
    /// What the tile says over the show's name.
    var title: Text {
        switch self {
        case .season: Text("New Season")
        case .episode: Text("New Episode")
        }
    }
}
