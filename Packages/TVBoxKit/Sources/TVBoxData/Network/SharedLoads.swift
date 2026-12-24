import Foundation

/// One load per key at a time, shared by everyone who asks for it meanwhile, and called off once none of them still wants it.
actor SharedLoads<Key: Hashable & Sendable, Value: Sendable> {
    private var running: [Key: SharedLoad<Value>] = [:]

    func value(for key: Key, load: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let task = join(key, load: load)
        return try await withTaskCancellationHandler {
            do {
                let value = try await task.value
                leave(key, task)
                return value
            } catch {
                leave(key, task)
                throw error
            }
        } onCancel: {
            Task { await self.cancelIfAlone(key, task) }
        }
    }

    private func join(_ key: Key, load: @escaping @Sendable () async throws -> Value) -> Task<Value, any Error> {
        if let shared = running[key] {
            running[key]?.waiters += 1
            return shared.task
        }
        let task = Task { try await load() }
        running[key] = SharedLoad(task: task, waiters: 1)
        return task
    }

    private func leave(_ key: Key, _ task: Task<Value, any Error>) {
        guard let shared = running[key], shared.task == task else { return }
        if shared.waiters <= 1 {
            running[key] = nil
        } else {
            running[key]?.waiters -= 1
        }
    }

    /// Stops the load when the one who gave up was the only one waiting for it.
    private func cancelIfAlone(_ key: Key, _ task: Task<Value, any Error>) {
        guard let shared = running[key], shared.task == task, shared.waiters <= 1 else { return }
        task.cancel()
        running[key] = nil
    }
}

/// A load in flight and how many are waiting for it.
private nonisolated struct SharedLoad<Value: Sendable>: Sendable {
    let task: Task<Value, any Error>
    var waiters: Int
}
