import TVBoxData

/// What the date sheet records once the member picks a day.
enum DatePrompt: Identifiable {
    case episode(TmdbEpisode)
    case season
    case allEpisodes
    case rewatch

    var id: String {
        switch self {
        case .episode(let episode): "episode-\(episode.id)"
        case .season: "season"
        case .allEpisodes: "all"
        case .rewatch: "rewatch"
        }
    }
}
