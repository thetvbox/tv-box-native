import Foundation
import Observation

/// When to ask for an App Store rating: rarely, and only right after someone who has settled in finishes a show or marks enough episodes.
@MainActor
@Observable
public final class RatingPrompt {
    /// Whether what they just did earns asking at the next quiet moment; a new launch never starts with it.
    public private(set) var isDue = false

    @ObservationIgnored private let version: String
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date

    /// `version` is the release asking, since each asks at most once.
    public init(version: String, defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.version = version
        self.defaults = defaults
        self.now = now
        if defaults.object(forKey: ShellConstants.Rating.firstUseKey) == nil {
            defaults.set(now(), forKey: ShellConstants.Rating.firstUseKey)
        }
    }

    /// Counts a show the member just watched to its end.
    public func finishedShow() {
        add(ShellConstants.Rating.finishedShow)
    }

    /// Counts an episode the member marked watched on Home.
    public func markedEpisode() {
        add(ShellConstants.Rating.markedEpisode)
    }

    /// Remembers asking, so the next time takes a new release, months, and more watching.
    public func asked() {
        defaults.set(version, forKey: ShellConstants.Rating.versionKey)
        defaults.set(now(), forKey: ShellConstants.Rating.askedKey)
        defaults.set(0, forKey: ShellConstants.Rating.pointsKey)
        isDue = false
    }

    private func add(_ points: Int) {
        defaults.set(self.points + points, forKey: ShellConstants.Rating.pointsKey)
        isDue = isEarned
    }

    private var points: Int { defaults.integer(forKey: ShellConstants.Rating.pointsKey) }

    private var isEarned: Bool {
        points >= ShellConstants.Rating.pointsNeeded
            && defaults.string(forKey: ShellConstants.Rating.versionKey) != version
            && hasPassed(ShellConstants.Rating.settlingIn, since: ShellConstants.Rating.firstUseKey)
            && hasPassed(ShellConstants.Rating.betweenAsks, since: ShellConstants.Rating.askedKey)
    }

    /// Whether this long has gone by since the kept date, or there's none to wait on.
    private func hasPassed(_ wait: TimeInterval, since key: String) -> Bool {
        guard let date = defaults.object(forKey: key) as? Date else { return true }
        return now().timeIntervalSince(date) >= wait
    }
}
