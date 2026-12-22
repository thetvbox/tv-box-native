import Foundation
import TVBoxData

/// How the member has tuned Picks for You; empty is the app's own reading of what they watch.
public nonisolated struct PicksTuning: Codable, Equatable, Sendable {
    /// How new a pick has to be.
    public enum Age: String, Codable, CaseIterable, Sendable {
        /// Began within the last year.
        case new
        /// Popular right now, or began in the last few years.
        case current
        case any
    }

    /// Whether a genre is suggested more, less, or as often as the member's watching says.
    public enum Level: Sendable {
        case usual, more, less

        /// What a tap turns it into: more, then less, then back to usual.
        var next: Level {
            switch self {
            case .usual: .more
            case .more: .less
            case .less: .usual
            }
        }
    }

    var more: Set<Int> = []
    var less: Set<Int> = []
    public var age: Age = .current
    /// The services picks have to be on, by TMDB's names; empty means any.
    public internal(set) var services: Set<String> = []
    /// Shows whose watching doesn't count toward the picks.
    var ignored: Set<Int> = []
    public internal(set) var moreLike: [ShowRef] = []
    public internal(set) var lessLike: [ShowRef] = []

    public init() {}

    public var isUntouched: Bool { self == PicksTuning() }

    public func level(of genre: Int) -> Level {
        if more.contains(genre) { .more } else if less.contains(genre) { .less } else { .usual }
    }

    mutating func set(_ genre: Int, to level: Level) {
        more.remove(genre)
        less.remove(genre)
        switch level {
        case .more: more.insert(genre)
        case .less: less.insert(genre)
        case .usual: break
        }
    }
}

/// Keeps a member's tuning on this device.
struct PicksTuningStore {
    let defaults: UserDefaults
    let userID: UUID

    private var key: String { SearchConstants.tuningKeyPrefix + userID.uuidString }

    func read() -> PicksTuning {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(PicksTuning.self, from: $0) } ?? PicksTuning()
    }

    func save(_ tuning: PicksTuning) {
        guard !tuning.isUntouched, let data = try? JSONEncoder().encode(tuning) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }
}
