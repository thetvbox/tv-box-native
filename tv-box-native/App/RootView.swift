import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// Switches on `AuthModel.phase`; each branch is a full screen.
struct RootView: View {
    @State private var authModel: AuthModel
    @State private var showingPrivacyPolicy = false
    private let profileBackend: ProfileBackend

    init(authModel: AuthModel, profileBackend: ProfileBackend) {
        _authModel = State(initialValue: authModel)
        self.profileBackend = profileBackend
    }

    var body: some View {
        Group {
            switch authModel.phase {
            case .loading:
                ProgressView()
                    .accessibilityLabel("Loading")

            case .accountError(let message):
                AccountErrorView(message: message) {
                    Task { await authModel.resolveAccount() }
                }

            case .signedOut:
                NavigationStack {
                    SignInView(authModel: authModel) { showingPrivacyPolicy = true }
                }

            case .linkOrCreate:
                LinkOrCreateView(authModel: authModel)

            case .onboarding(let user, let missingSteps):
                OnboardingView(user: user, missingSteps: missingSteps, profileBackend: profileBackend, authModel: authModel)

            case .ready(let user):
                MainPlaceholderView(user: user, authModel: authModel)
            }
        }
        .tint(Palette.accent)
        .motionSensitiveAnimation(value: authModel.phase)
        .task { await authModel.resolveAccount() }
        .sheet(isPresented: $showingPrivacyPolicy) {
            NavigationStack {
                PrivacyPolicyView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(role: .close) { showingPrivacyPolicy = false }
                        }
                    }
            }
        }
    }
}

#Preview {
    let backend = OfflineBackend(scenario: .signedOut)
    RootView(authModel: AuthModel(backend: backend), profileBackend: backend)
}
