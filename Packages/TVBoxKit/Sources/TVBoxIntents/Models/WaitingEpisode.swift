import Foundation

/// An episode out and waiting for the member, with how far through its show they are.
public struct WaitingEpisode: Codable, Hashable, Identifiable, Sendable {
    public let showID: Int
    public let showName: String
    public let posterPath: String?
    public let season: Int
    public let number: Int
    public let title: String?
    /// True when it aired in the last week.
    public let isNew: Bool
    public let watched: Int
    public let total: Int

    public init(
        showID: Int,
        showName: String,
        posterPath: String?,
        season: Int,
        number: Int,
        title: String?,
        isNew: Bool,
        watched: Int,
        total: Int
    ) {
        self.showID = showID
        self.showName = showName
        self.posterPath = posterPath
        self.season = season
        self.number = number
        self.title = title
        self.isNew = isNew
        self.watched = watched
        self.total = total
    }

    public var id: Int { showID }

    /// The share of the show watched, from 0 to 1.
    public var progress: Double {
        total > 0 ? min(1, Double(watched) / Double(total)) : 0
    }

    /// The show it belongs to, as Siri and Shortcuts know it.
    public var show: ShowEntity {
        ShowEntity(id: showID, name: showName, posterPath: posterPath)
    }

    /// "S2 E5", as Home writes it.
    public var code: String {
        String(localized: "S\(season) E\(number)", bundle: .module)
    }
}
