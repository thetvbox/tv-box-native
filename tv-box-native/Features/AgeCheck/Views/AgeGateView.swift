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

    var body: some View {
        if #available(iOS 26, *) {
            AppleAgeGate(gate: gate, signal: signal, onSignOut: onSignOut, content: content)
        } else {
            AgeGateBody(gate: gate, signal: signal, askApple: nil, onSignOut: onSignOut, content: content)
        }
    }
}

/// The gate from iOS 26, where Apple's own sheet can ask someone to share their age range.
@available(iOS 26, *)
private struct AppleAgeGate<Content: View>: View {
    let gate: AgeGate
    let signal: any AgeSignal
    let onSignOut: () -> Void
    let content: Content
    @Environment(\.requestAgeRange) private var requestAgeRange

    var body: some View {
        AgeGateBody(gate: gate, signal: signal, askApple: askApple, onSignOut: onSignOut, content: content)
    }

    private func askApple() async throws -> DeclaredAge {
        try await AppleAgeSignal.declaredAge(asking: AgeRangeRequest(ask: requestAgeRange))
    }
}

/// The app once someone may use it, or why they can't yet.
private struct AgeGateBody<Content: View>: View {
    let gate: AgeGate
    let signal: any AgeSignal
    /// Apple's sheet, which iOS 18 doesn't have.
    let askApple: (() async throws -> DeclaredAge)?
    let onSignOut: () -> Void
    let content: Content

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
                        .foregroundStyle(Palette.secondaryText)
                } actions: {
                    Button("Sign Out", action: onSignOut)
                        .secondaryActionStyle()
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
        guard let askApple else { throw AppleAgeCheckUnavailable() }
        return try await askApple()
    }
}

/// Apple's age sheet asked for on a system without it, which the gate shows as a check that didn't answer.
private struct AppleAgeCheckUnavailable: Error {}

#Preview("Under Age") {
    let gate = AgeGate(defaults: .standard)
    AgeGateView(gate: gate, signal: PreviewAgeSignal(age: .minor), onSignOut: {}, content: { Text(verbatim: "TV Box") })
}

#Preview("No Answer") {
    AgeGateView(
        gate: AgeGate(defaults: .standard), signal: PreviewAgeSignal(age: nil), onSignOut: {}, content: { Text(verbatim: "TV Box") }
    )
}

/// An age check that's always asked for, answering with one age or not at all.
private struct PreviewAgeSignal: AgeSignal {
    let age: DeclaredAge?

    func isRequired() async throws -> Bool { true }

    func standInAge() async throws -> DeclaredAge? {
        guard let age else { throw AppleAgeCheckUnavailable() }
        return age
    }
}
