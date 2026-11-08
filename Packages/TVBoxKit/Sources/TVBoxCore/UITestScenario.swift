/// The offline starting point a UI test launches the app in.
public nonisolated enum UITestScenario: String, CaseIterable, Sendable {
    case signedOut
    case needsAccount
    case onboarding
    case ready
    case watching
    case locked
}
