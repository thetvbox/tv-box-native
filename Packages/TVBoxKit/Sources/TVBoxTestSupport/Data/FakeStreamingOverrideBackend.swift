import Foundation
import TVBoxData

/// In-memory override backend; it can be told to fail.
public final class FakeStreamingOverrideBackend: StreamingOverrideBackend, @unchecked Sendable {
    public var overrides: [Int: StreamingOverride]
    public var failure: (any Error)?
    public var onFetch: (@Sendable () async -> Void)?

    public private(set) var fetchedBatches: [[Int]] = []

    public init(overrides: [Int: StreamingOverride] = [:]) {
        self.overrides = overrides
    }

    public func fetch(showID: Int) async throws -> StreamingOverride? {
        if let failure { throw failure }
        return overrides[showID]
    }

    public func fetch(showIDs: [Int]) async throws -> [Int: StreamingOverride] {
        fetchedBatches.append(showIDs)
        await onFetch?()
        if let failure { throw failure }
        return overrides.filter { showIDs.contains($0.key) }
    }

    public func set(showID: Int, provider: ProviderChoice, updatedBy: UUID) async throws -> StreamingOverride {
        if let failure { throw failure }
        let value = DataFixtures.streamingOverride(show: showID, provider: provider.name, by: updatedBy)
        overrides[showID] = value
        return value
    }

    public func clear(showID: Int) async throws {
        if let failure { throw failure }
        overrides[showID] = nil
    }
}
