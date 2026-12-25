import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxOnboarding
import TVBoxShell
import TVBoxSocial

/// Switches on `AuthModel.phase`; each branch is a full screen, and the signed-in app sits behind the app lock.
struct RootView: View {
    @State private var authModel: AuthModel
    @State private var legalDocument: LegalDocument?
    @State private var signedInThisLaunch = false
    @Environment(\.scenePhase) private var scenePhase
    private let environment: AppEnvironment

    init(environment: AppEnvironment) {
        _authModel = State(initialValue: environment.authModel)
        self.environment = environment
    }

    private var appLock: AppLock { environment.appLock }

    var body: some View {
        Group {
            switch authModel.phase {
            case .loading:
                ProgressView()
                    .accessibilityLabel("Loading")

            case .accountError(let message):
                AccountErrorView(message: message) {
                    Task { await authModel.resolveAccount() }
                } onSignOut: {
                    Task { await authModel.signOut() }
                }

            case .signedOut:
                SignInView(authModel: authModel, offersSavedPasskey: !environment.isOffline) { legalDocument = $0 }

            case .linkOrCreate:
                LinkOrCreateView(authModel: authModel)

            case .onboarding(let user, let missingSteps):
                OnboardingView(user: user, missingSteps: missingSteps, profileBackend: environment.profileBackend, authModel: authModel)

            case .ready(let user):
                ZStack {
                    if appLock.coversApp {
                        AppLockView(appLock: appLock)
                            .transition(.opacity)
                    } else {
                        AgeGateView(gate: environment.ageGate, signal: environment.ageSignal) {
                            Task { await authModel.signOut() }
                        } content: {
                            MainTabView(user: user, environment: environment)
                        }
                        .privacyCovered(appLock.isObscured)
                    }
                }
                .motionSensitiveAnimation(value: appLock.coversApp)
                .sensoryFeedback(.success, trigger: appLock.isLocked) { wasLocked, isLocked in wasLocked && !isLocked }
            }
        }
        .tint(Palette.accent)
        .readsPageMargin()
        // Hides the scroll bar along the side of every page.
        .scrollIndicators(.hidden, axes: .vertical)
        .environment(\.backgroundMotion, !environment.isOffline || OfflineConstants.keepsMotion)
        .environment(\.imagePipeline, environment.images)
        .environment(\.memberPictures, environment.pictures)
        .environment(\.hidesSpoilers, environment.viewing.hidesSpoilers)
        .preferredColorScheme(environment.appearance.preference.colorScheme)
        .motionSensitiveAnimation(value: authModel.phase)
        .privacyWindow(appLock.isObscured)
        .onOpenURL(perform: environment.routes.openLink)
        .onContinueUserActivity(ShowHandoff.activityType, perform: environment.routes.continueHandoff)
        .task { await authModel.resolveAccount() }
        .onChange(of: scenePhase, initial: true) { _, phase in
            Task { await appLock.sceneChanged(to: phase) }
            // Leaving the app keeps what Home and the profiles read, so the next launch shows them at once.
            if phase == .background { environment.data.members.keepSnapshots() }
        }
        .onChange(of: authModel.phase) { old, new in
            switch new {
            case .signedOut, .linkOrCreate, .onboarding: signedInThisLaunch = true
            case .loading, .accountError, .ready: break
            }
            // Signing out leaves nothing of anyone's library on the phone.
            if case .signedOut = new { environment.data.members.forgetSnapshots() }
            guard !(old.isReady && new.isReady) else { return }
            Task { await accountChanged(ready: new.isReady) }
        }
        .sensoryFeedback(.error, trigger: authModel.signInError) { _, error in error != nil }
        .sheet(item: $legalDocument) { document in
            NavigationStack {
                document.page
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            CloseButton { legalDocument = nil }
                        }
                    }
            }
        }
    }

    private func accountChanged(ready: Bool) async {
        await appLock.accountChanged(ready: ready, freshSignIn: signedInThisLaunch)
        if ready {
            await environment.push.accountReady()
        } else {
            environment.push.accountEnded()
            environment.pictures.reset()
            environment.routes.showingNotifications = false
            environment.routes.showingSettings = false
            environment.routes.selectedTab = .home
            environment.routes.homePath = []
            environment.routes.searchPath = []
            environment.routes.activityPath = []
            environment.routes.profilePath = []
            environment.routes.notificationsPath = []
            environment.routes.searchQuery = ""
            environment.routes.searchTokens = []
            await environment.notifications.reset()
            await environment.glance.signedOut()
        }
    }
}

#Preview {
    RootView(environment: PreviewSamples.environment(.signedOut))
}
