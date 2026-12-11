import DeclaredAgeRange
import TVBoxCore
import TVBoxShell

/// Apple's Declared Age Range, which answers with its own sheet rather than a stand-in.
struct AppleAgeSignal: AgeSignal {
    @concurrent nonisolated func isRequired() async throws -> Bool {
        try await AgeRangeService.shared.isEligibleForAgeFeatures
    }

    func standInAge() async throws -> DeclaredAge? {
        nil
    }

    /// Shows Apple's sheet asking someone to share their age range, and reads the answer.
    @concurrent nonisolated static func declaredAge(asking request: AgeRangeRequest) async throws -> DeclaredAge {
        DeclaredAge(try await request.ask(ageGates: AgePolicy.minimumAge))
    }
}

/// SwiftUI's age-range request, handed off the main actor; the system presents its sheet on the main actor itself.
nonisolated struct AgeRangeRequest: @unchecked Sendable {
    let ask: DeclaredAgeRangeAction
}

nonisolated extension DeclaredAge {
    /// Apple's answer to the one gate TV Box asks about: whether someone is old enough.
    init(_ response: AgeRangeService.Response) {
        self = switch response {
        case .sharing(let range): (range.lowerBound ?? 0) >= AgePolicy.minimumAge ? .adult : .minor
        case .declinedSharing: .declined
        @unknown default: .declined
        }
    }
}
