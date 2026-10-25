private enum EventuallyLimits {
    static let turns = 1_000
}

/// Gives background work a few turns to finish, then reports whether the condition holds.
@MainActor
public func eventually(_ condition: @MainActor () -> Bool) async -> Bool {
    for _ in 0..<EventuallyLimits.turns {
        if condition() { return true }
        await Task.yield()
    }
    return condition()
}
