import DeclaredAgeRange
import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxShell

/// Holds the app behind Apple's age check where the law asks for one; adults go straight through, as everyone does elsewhere.
struct AgeGateView<Content: View>: View {
    let gate: AgeGate
    let signal: any AgeSignal
    let onSignOut: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.requestAgeRange) private var requestAgeRange

    var body: some View {
        Group {
            switch gate.state {
            case .allowed:
                content
            case .checking:
                LoadingIndicator()
            case .underage:
                ContentUnavailableView {
                    Label("TV Box Is for Adults", systemImage: AgeCheckConstants.underageSymbol)
                } description: {
                    Text("You need to be \(AgePolicy.minimumAge) or older to use TV Box.")
                } actions: {
                    Button("Sign Out", action: onSignOut)
                        .buttonStyle(.glass)
                        .accessibilityIdentifier(AccessibilityID.AgeCheck.signOut)
                }
            case .failed:
                LoadFailureView(
                    title: "Couldn't Confirm Your Age",
                    message: String(localized: "Apple's age check didn't answer. Try again."),
                    retryID: AccessibilityID.AgeCheck.retry
                ) {
                    await verify()
                }
            }
        }
        .task { await verify() }
    }

    private func verify() async {
        await gate.verify(isRequired: signal.isRequired, declaredAge: declaredAge)
    }

    private func declaredAge() async throws -> DeclaredAge {
        if let age = try await signal.standInAge() { return age }
        return try await askApple()
    }

    /// Apple's own sheet asking someone to share their age range.
    private func askApple() async throws -> DeclaredAge {
        try await AppleAgeSignal.declaredAge(asking: AgeRangeRequest(ask: requestAgeRange))
    }
}
