import Foundation
import Supabase
import Synchronization

nonisolated final class InMemoryAuthStorage: AuthLocalStorage, Sendable {
    private let values = Mutex<[String: Data]>([:])

    init() {}

    func store(key: String, value: Data) throws {
        values.withLock { $0[key] = value }
    }

    func retrieve(key: String) throws -> Data? {
        values.withLock { $0[key] }
    }

    func remove(key: String) throws {
        values.withLock { $0[key] = nil }
    }
}
