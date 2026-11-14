private enum EventuallyLimits {
    static let turns = 1_000
}

@MainActor
public func eventually(_ condition: @MainActor () -> Bool) async -> Bool {
    for _ in 0..<EventuallyLimits.turns {
        if condition() { return true }
        await Task.yield()
    }
    return condition()
}
