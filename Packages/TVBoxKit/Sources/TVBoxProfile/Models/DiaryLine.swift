import Foundation
import TVBoxData

/// What a diary entry says happened: the episodes watched, a rating, or a rewatch, short on screen and in full words for VoiceOver.
public nonisolated struct DiaryLine: Sendable {
    public let entry: DiaryEntry

    public init(entry: DiaryEntry) {
        self.entry = entry
    }

    public var text: String {
        switch (entry.kind, entry.episodes) {
        case (.rated, _):
            String(localized: "Rated", bundle: .module)
        case (.rewatched, _):
            String(localized: "Rewatched", bundle: .module)
        case (.watched, .single(let key, let name?)):
            String(localized: "Watched S\(key.season), E\(key.episode) · \(name)", bundle: .module)
        case (.watched, .single(let key, nil)):
            String(localized: "Watched S\(key.season), E\(key.episode)", bundle: .module)
        case (.watched, .range(let season, let first, let last)):
            String(localized: "Watched S\(season), E\(first)–\(last)", bundle: .module)
        case (.watched, .scattered(let season, let episodes)):
            String(localized: "Watched S\(season), E\(Self.listed(episodes))", bundle: .module)
        case (.watched, .seasons(let first, let last)) where first == last:
            // Some of a season isn't all of it, so the episodes are counted.
            String(AttributedString(
                localized: "Watched ^[\(entry.episodeCount ?? 0) episode](inflect: true) of Season \(first)", bundle: .module
            ).characters)
        case (.watched, .seasons(let first, let last)):
            String(localized: "Watched Seasons \(first)–\(last)", bundle: .module)
        case (.watched, .none):
            // Only a summary row missing its episode numbers lands here, so it counts the episodes instead.
            String(AttributedString(localized: "Watched ^[\(entry.episodeCount ?? 0) episode](inflect: true)", bundle: .module).characters)
        }
    }

    public var spoken: String {
        switch (entry.kind, entry.episodes) {
        case (.watched, .single(let key, let name?)):
            String(localized: "Watched Season \(key.season), Episode \(key.episode), \(name)", bundle: .module)
        case (.watched, .single(let key, nil)):
            String(localized: "Watched Season \(key.season), Episode \(key.episode)", bundle: .module)
        case (.watched, .range(let season, let first, let last)):
            String(localized: "Watched Season \(season), Episodes \(first) to \(last)", bundle: .module)
        case (.watched, .scattered(let season, let episodes)):
            String(localized: "Watched Season \(season), Episodes \(Self.listed(episodes))", bundle: .module)
        case (.watched, .seasons(let first, let last)) where first < last:
            String(localized: "Watched Seasons \(first) to \(last)", bundle: .module)
        default:
            text
        }
    }

    private static func listed(_ episodes: [Int]) -> String {
        episodes.map(String.init).formatted(.list(type: .and))
    }
}
