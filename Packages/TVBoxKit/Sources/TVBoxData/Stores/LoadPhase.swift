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

    /// True once a read has come back, whether or not it worked.
    public var isSettled: Bool {
        self == .loaded || self == .failed
    }

    /// A failed read fails a screen still loading; one already showing rows keeps them.
    public mutating func fail() {
        if self != .loaded { self = .failed }
    }
}
