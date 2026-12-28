import Foundation
import TVBoxData

/// Something everyone can picture, and about how many minutes one of it takes.
public nonisolated struct WatchTimeActivity: Equatable, Sendable {
    /// What it's called in plain words, such as "therapy sessions", which also tells it from the others.
    public let name: String
    public let minutes: Int

    public init(name: String, minutes: Int) {
        self.name = name
        self.minutes = minutes
    }
}

/// How many times over a stretch of watching fills an activity, such as 9 flights from New York to Tokyo.
public nonisolated struct WatchTimeComparison: Equatable, Sendable {
    public let name: String
    public let count: Int

    public init(name: String, count: Int) {
        self.name = name
        self.count = count
    }
}

/// The comparisons one member sees in one day: what suits their shows first, then the rest in an order of their own.
public nonisolated struct WatchTimeDeck: Equatable, Sendable {
    public let comparisons: [WatchTimeComparison]

    /// Leaves out what the minutes don't fill once, and what they fill too many times to picture.
    public init(minutes: Int, activities: [WatchTimeActivity], picks: [String], member: UUID, day: Date) {
        let fitting = activities.compactMap { activity -> WatchTimeComparison? in
            let count = minutes / activity.minutes
            return (1...ProfileConstants.mostComparedCount).contains(count) ? WatchTimeComparison(name: activity.name, count: count) : nil
        }
        var order = DailyShuffle(member: member, day: day)
        let shuffled = fitting.shuffled(using: &order)
        comparisons = shuffled.filter { picks.contains($0.name) } + shuffled.filter { !picks.contains($0.name) }
    }

    /// The one on screen: the last one seen while it still fits, or the first.
    public func shown(seen: [String]) -> WatchTimeComparison? {
        comparisons.first { $0.name == seen.last } ?? comparisons.first
    }

    /// What a tap has seen next: one not seen yet, or a fresh round once every one has been.
    public func advanced(from seen: [String]) -> [String] {
        if let unseen = comparisons.first(where: { !seen.contains($0.name) }) { return seen + [unseen.name] }
        guard let again = comparisons.first(where: { $0.name != seen.last }) else { return seen }
        return [again.name]
    }
}

/// The same order all day for one member, and another tomorrow or for anyone else.
private nonisolated struct DailyShuffle: RandomNumberGenerator {
    private var state: UInt64

    init(member: UUID, day: Date) {
        let date = Calendar.localGregorian.dateComponents([.year, .month, .day], from: day)
        let key = "\(member.uuidString) \(date.year ?? 0) \(date.month ?? 0) \(date.day ?? 0)"
        state = key.utf8.reduce(ProfileConstants.Shuffle.offset) { ($0 ^ UInt64($1)) &* ProfileConstants.Shuffle.prime }
    }

    mutating func next() -> UInt64 {
        state &+= ProfileConstants.Shuffle.step
        let first = (state ^ (state >> ProfileConstants.Shuffle.firstShift)) &* ProfileConstants.Shuffle.firstMultiplier
        let second = (first ^ (first >> ProfileConstants.Shuffle.secondShift)) &* ProfileConstants.Shuffle.secondMultiplier
        return second ^ (second >> ProfileConstants.Shuffle.lastShift)
    }
}
