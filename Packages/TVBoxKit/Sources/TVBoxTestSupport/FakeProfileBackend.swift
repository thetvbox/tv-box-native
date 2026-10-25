import Foundation
import TVBoxOnboarding

/// Configurable fake that records the saves it receives.
public final class FakeProfileBackend: ProfileBackend, @unchecked Sendable {
    public var failure: (any Error)?
    public var gate: AsyncGate?

    public private(set) var savedNames: [String] = []
    public private(set) var savedBirthdays: [Date] = []
    public private(set) var savedDisplayNames: [String?] = []
    public private(set) var completedUserIDs: [UUID] = []

    public init() {}

    public func saveName(userID: UUID, firstName: String, lastName: String) async throws {
        await gate?.wait()
        if let failure { throw failure }
        savedNames.append("\(firstName) \(lastName)")
    }

    public func saveBirthday(userID: UUID, date: Date) async throws {
        if let failure { throw failure }
        savedBirthdays.append(date)
    }

    public func saveDisplayName(userID: UUID, displayName: String?) async throws {
        if let failure { throw failure }
        savedDisplayNames.append(displayName)
    }

    public func completeProfile(userID: UUID) async throws {
        if let failure { throw failure }
        completedUserIDs.append(userID)
    }
}
