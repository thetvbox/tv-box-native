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

/// Gives background work a few turns to reach the gate, then reports whether it is waiting there.
public func eventuallyHeld(at gate: AsyncGate) async -> Bool {
    for _ in 0..<EventuallyLimits.turns {
        if await gate.isHolding { return true }
        await Task.yield()
    }
    return await gate.isHolding
}
