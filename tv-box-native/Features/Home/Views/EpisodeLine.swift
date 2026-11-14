import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxHome

/// "S2, E3 · Who Is Alive?" for an episode; the row or card holding it tells VoiceOver the full words.
struct EpisodeLine: View {
    let episode: TmdbEpisode

    var body: some View {
        Text("S\(episode.seasonNumber), E\(episode.episodeNumber) · \(episode.name)")
    }

    /// How VoiceOver says the episode: "Season 2, Episode 3, Who Is Alive?".
    static func spoken(_ episode: TmdbEpisode) -> Text {
        Text("Season \(episode.seasonNumber), Episode \(episode.episodeNumber), \(episode.name)")
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.home(for: AppUser.sample().id)
    VStack {
        if let episode = model.cards.first?.readyEpisode { EpisodeLine(episode: episode) }
    }
    .task { await model.load() }
}
