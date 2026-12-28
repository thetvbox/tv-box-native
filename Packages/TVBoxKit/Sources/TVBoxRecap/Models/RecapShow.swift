import Foundation
import TVBoxData

/// A show from the recap's year: how many of its episodes were watched and for how long, or how many times it was rewatched.
public nonisolated struct RecapShow: Identifiable, Equatable, Sendable {
    public let id: Int
    public let name: String
    public let posterPath: String?
    public let count: Int
    /// How long its episodes ran; none for a rewatch, or when no episode says.
    public let minutes: Int

    public init(id: Int, name: String, posterPath: String?, count: Int, minutes: Int = 0) {
        self.id = id
        self.name = name
        self.posterPath = posterPath
        self.count = count
        self.minutes = minutes
    }

    /// Whole hours, rounded to the nearest but never none; nil when no episode says how long it ran.
    public var hours: Int? {
        minutes > 0 ? max(WatchHours.rounded(minutes: minutes), 1) : nil
    }
}
