import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding
import TVBoxShell

/// Switches on `AuthModel.phase`; each branch is a full screen, and the signed-in app sits behind the app lock.
struct RootView: View {
    @State private var authModel: AuthModel
    @State private var showingPrivacyPolicy = false
    @State private var signedInThisLaunch = false
    @Environment(\.scenePhase) private var scenePhase
    private let profileBackend: ProfileBackend
    private let appLock: AppLock
    private let appearance: AppearanceStore

    init(environment: AppEnvironment) {
        _authModel = State(initialValue: environment.authModel)
        profileBackend = environment.profileBackend
        appLock = environment.appLock
        appearance = environment.appearance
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
                ZStack {
                    MainTabView(user: user, authModel: authModel, appearance: appearance)
                        .accessibilityHidden(appLock.isLocked)
                    if appLock.isLocked {
                        AppLockView(appLock: appLock)
                            .transition(.opacity)
                    }
                }
                .motionSensitiveAnimation(value: appLock.isLocked)
            }
        }
        .tint(Palette.accent)
        .preferredColorScheme(appearance.preference.colorScheme)
        .motionSensitiveAnimation(value: authModel.phase)
        .task { await authModel.resolveAccount() }
        .onChange(of: scenePhase, initial: true) { _, phase in
            Task { await appLock.sceneChanged(to: phase) }
        }
        .onChange(of: authModel.phase) { old, new in
            switch new {
            case .signedOut, .linkOrCreate, .onboarding: signedInThisLaunch = true
            case .loading, .accountError, .ready: break
            }
            guard !(old.isReady && new.isReady) else { return }
            Task { await appLock.accountChanged(ready: new.isReady, freshSignIn: signedInThisLaunch) }
        }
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
    RootView(environment: AppEnvironment(mode: .uiTest(.signedOut)))
}
