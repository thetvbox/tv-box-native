/// Where a store is in loading its rows.
public nonisolated enum LoadPhase: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case failed

    /// True when the rows haven't been read, or the last read failed.
    public var needsLoad: Bool {
        self == .idle || self == .failed
    }
}
