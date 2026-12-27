/// The offline starting point a UI test launches the app in.
public nonisolated enum UITestScenario: String, CaseIterable, Sendable {
    case signedOut
    /// Nobody has ever signed in here, so the app opens to look around.
    case browsing
    case needsAccount
    case onboarding
    case ready
    case watching
    case locked
}
