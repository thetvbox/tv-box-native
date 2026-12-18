import Foundation

/// Reads the episodes in a Trakt history export, the JSON list its API and data export write.
nonisolated enum TraktHistory {
    static func episodes(in data: Data) throws -> [ImportedEpisode] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = try? Date(text, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true)) { return date }
            return try Date(text, strategy: .iso8601)
        }
        return try decoder.decode([TraktWatch].self, from: data).compactMap(\.episode)
    }
}

/// One entry of Trakt's history; only episodes matter, and every field may be missing in an older export.
private nonisolated struct TraktWatch: Decodable {
    let type: String?
    let watchedAt: Date?
    let show: TraktShow?
    let episodeDetails: TraktEpisode?

    enum CodingKeys: String, CodingKey {
        case type, show
        case watchedAt = "watched_at"
        case episodeDetails = "episode"
    }

    var episode: ImportedEpisode? {
        guard type == ImportConstants.traktEpisodeType, let show, let episodeDetails,
              let season = episodeDetails.season, let number = episodeDetails.number else { return nil }
        return ImportedEpisode(
            show: ImportedShowID(tmdb: show.ids?.tmdb, tvdb: show.ids?.tvdb, title: show.title ?? ""),
            season: season,
            episode: number,
            watchedAt: watchedAt,
            runtimeMinutes: episodeDetails.runtime
        )
    }
}

private nonisolated struct TraktShow: Decodable {
    let title: String?
    let ids: TraktIDs?
}

private nonisolated struct TraktIDs: Decodable {
    let tmdb: Int?
    let tvdb: Int?
}

private nonisolated struct TraktEpisode: Decodable {
    let season: Int?
    let number: Int?
    let runtime: Int?
}
