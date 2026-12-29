import Foundation
import TVBoxData

public final class FakeStreamingOverrideBackend: StreamingOverrideBackend, @unchecked Sendable {
    public var overrides: [Int: StreamingOverride]
    public var failure: (any Error)?
    public var onFetch: (@Sendable () async -> Void)?

    /// How many times every choice was read.
    public private(set) var fetches = 0

    public init(overrides: [Int: StreamingOverride] = [:]) {
        self.overrides = overrides
    }

    public func fetch(showID: Int) async throws -> StreamingOverride? {
        if let failure { throw failure }
        return overrides[showID]
    }

    public func fetchChoices() async throws -> [Int: StreamingOverride] {
        fetches += 1
        let answer = overrides
        await onFetch?()
        if let failure { throw failure }
        return answer
    }

    public func set(showID: Int, provider: ProviderChoice, memberID: UUID) async throws -> StreamingOverride {
        if let failure { throw failure }
        let value = DataFixtures.streamingOverride(show: showID, provider: provider.name)
        overrides[showID] = value
        return value
    }

    public func clear(showID: Int) async throws {
        if let failure { throw failure }
        overrides[showID] = nil
    }
}
