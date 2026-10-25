/// Where a store is in loading its rows.
public nonisolated enum LoadPhase: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case failed
}
