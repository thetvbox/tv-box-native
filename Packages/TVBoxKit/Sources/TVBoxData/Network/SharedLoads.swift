import Foundation

/// One load per key at a time, shared by everyone who asks for it meanwhile, and called off once none of them still wants it.
actor SharedLoads<Key: Hashable & Sendable, Value: Sendable> {
    private var running: [Key: SharedLoad<Value>] = [:]

    func value(for key: Key, load: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let waiter = UUID()
        let task = join(key, waiter, load: load)
        return try await withTaskCancellationHandler {
            defer { leave(key, task, waiter) }
            return try await task.value
        } onCancel: {
            Task { await self.leave(key, task, waiter) }
        }
    }

    private func join(
        _ key: Key, _ waiter: UUID, load: @escaping @Sendable () async throws -> Value
    ) -> Task<Value, any Error> {
        if let shared = running[key] {
            running[key]?.waiters.insert(waiter)
            return shared.task
        }
        let task = Task { try await load() }
        running[key] = SharedLoad(task: task, waiters: [waiter])
        return task
    }

    /// Counts out someone who has the answer or gave up, and stops the load once nobody is waiting for it.
    private func leave(_ key: Key, _ task: Task<Value, any Error>, _ waiter: UUID) {
        guard running[key]?.task == task else { return }
        running[key]?.waiters.remove(waiter)
        guard running[key]?.waiters.isEmpty == true else { return }
        task.cancel()
        running[key] = nil
    }
}

/// A load in flight and who is waiting for it.
private nonisolated struct SharedLoad<Value: Sendable>: Sendable {
    let task: Task<Value, any Error>
    var waiters: Set<UUID>
}
