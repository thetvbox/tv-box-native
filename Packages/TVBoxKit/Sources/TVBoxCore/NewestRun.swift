import Foundation

/// Runs one piece of work at a time and cuts short the one before, so the newest always lands last.
@MainActor
public final class NewestRun {
    private var working: Task<Void, Never>?

    public init() {}

    public func run(_ work: @escaping @MainActor () async -> Void) async {
        let previous = working
        previous?.cancel()
        let next = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            await work()
        }
        working = next
        await next.value
    }
}
