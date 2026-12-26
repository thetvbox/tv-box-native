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

    /// Leaves loading after a cancelled read, unless another read has settled it since; one that began during another goes back to idle.
    mutating func cancelRead(startedFrom before: LoadPhase) {
        if self == .loading { self = before == .loading ? .idle : before }
    }

    /// A failed read fails a screen still loading; one already showing rows keeps them.
    public mutating func fail() {
        if self != .loaded { self = .failed }
    }
}
