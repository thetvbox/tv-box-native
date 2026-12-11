import Foundation
import TVBoxCore
import TVBoxShell

/// A stand-in for Apple's age check: no check unless a test asks for one, answering adult or, with `-uitest-minor`, under age.
struct OfflineAgeSignal: AgeSignal {
    let faults: OfflineFaults
    private var arguments: [String] {
        ProcessInfo.processInfo.arguments
    }

    func isRequired() async throws -> Bool {
        arguments.contains(OfflineConstants.ageCheckArgument) || arguments.contains(OfflineConstants.minorArgument)
    }

    func standInAge() async throws -> DeclaredAge? {
        try await faults.failIfAsked()
        return arguments.contains(OfflineConstants.minorArgument) ? .minor : .adult
    }
}
