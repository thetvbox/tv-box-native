import Foundation

/// Something everyone can picture that takes as long as some stretch of watching, such as laps of the Earth on the Space Station.
public nonisolated struct WatchTimeComparison: Equatable, Sendable {
    /// The things to compare with, and about how many minutes each takes.
    public enum Kind: Int, CaseIterable, Sendable {
        /// The International Space Station goes around the Earth about every hour and a half.
        case orbits = 93
        /// Nonstop from New York to Tokyo.
        case flights = 840
        case movies = 120
        case matches = 90
        /// At the pace of an ordinary runner rather than a champion.
        case marathons = 270
        /// From launch to lunar orbit, as Apollo 11 flew it.
        case moonTrips = 4_560
        /// Coast to coast from New York to Los Angeles, behind the wheel the whole way.
        case roadTrips = 2_460
        case nights = 480
    }

    public let kind: Kind
    public let count: Int

    public init(kind: Kind, count: Int) {
        self.kind = kind
        self.count = count
    }

    /// What a stretch of watching fills at least once, the easiest number to picture first.
    public static func fitting(_ minutes: Int) -> [WatchTimeComparison] {
        Kind.allCases
            .filter { minutes >= $0.rawValue }
            .map { WatchTimeComparison(kind: $0, count: minutes / $0.rawValue) }
            .sorted { $0.distance < $1.distance }
    }

    /// How many times over or under a handful the count is.
    private var distance: Double {
        abs(log(Double(count) / ProfileConstants.easyCount))
    }
}
