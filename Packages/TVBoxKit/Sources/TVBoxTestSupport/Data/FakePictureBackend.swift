import Foundation
import TVBoxData

public final class FakePictureBackend: PictureBackend, @unchecked Sendable {
    public var failure: (any Error)?
    public var gate: AsyncGate?
    public private(set) var saved: [Data] = []
    public private(set) var removals = 0

    public init() {}

    public func save(_ picture: Data, userID: UUID) async throws -> String {
        await gate?.wait()
        if let failure { throw failure }
        saved.append(picture)
        return "\(userID.uuidString.lowercased())/\(saved.count).jpg"
    }

    public func remove(userID: UUID) async throws {
        if let failure { throw failure }
        removals += 1
    }
}
