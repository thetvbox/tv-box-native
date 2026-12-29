import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxOnboarding
import TVBoxShell
import TVBoxSocial

/// Switches on `AuthModel.phase`; each branch is a full screen, and the signed-in app sits behind the app lock.
struct RootView: View {
    @State private var authModel: AuthModel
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
                SignInView(authModel: authModel, offersSavedPasskey: !environment.isOffline)

            case .browsing:
                AgeGateView(gate: environment.ageGate, signal: environment.ageSignal, onSignOut: nil) {
                    VisitorTabView(environment: environment)
                }

            case .linkOrCreate:
                LinkOrCreateView(authModel: authModel)

            case .onboarding(let user):
                OnboardingView(user: user, profileBackend: environment.profileBackend, authModel: authModel)

            case .ready(let user):
                ZStack {
                    if appLock.coversApp {
                        AppLockView(appLock: appLock)
                            .transition(.opacity)
                    } else {
                        AgeGateView(gate: environment.ageGate, signal: environment.ageSignal) {
                            Task {
                                await environment.push.signOut()
                                await authModel.signOut()
                            }
                        } content: {
                            if authModel.isNewMember {
                                PickShowsView(
                                    user: user, data: environment.data, routes: environment.routes, gate: environment.gate,
                                    artwork: environment.images,
                                    onDone: authModel.welcomed
                                )
                                .transition(.opacity)
                            } else {
                                MainTabView(user: user, environment: environment)
                            }
                        }
                    }
                }
                .motionSensitiveAnimation(value: appLock.coversApp)
                .motionSensitiveAnimation(value: authModel.isNewMember)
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
        .task {
            authModel.beforeLeavingBrowsing = { [gate = environment.gate] in await gate.leave() }
            await authModel.resolveAtLaunch()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            Task { await appLock.sceneChanged(to: phase) }
            // Leaving the app keeps what Home and the profiles read, so the next launch shows them at once.
            if phase == .background { environment.data.members.keepSnapshots() }
        }
        .onChange(of: authModel.phase) { old, new in
            switch new {
            case .signedOut, .browsing, .linkOrCreate, .onboarding: signedInThisLaunch = true
            case .loading, .accountError, .ready: break
            }
            // Signing out leaves nothing of anyone's library on the phone, and the next sign-in starts from nothing.
            if new == .signedOut { environment.data.members.forgetEverything() }
            if old == .signedOut || old == .browsing { environment.data.members.startAfresh() }
            // Backing out of making an account forgets what it was for.
            if new == .browsing { environment.gate.cancel() }
            guard !(old.isReady && new.isReady) else { return }
            if old.isReady { environment.routes.reset() }
            Task { await accountChanged(ready: new.isReady) }
        }
        .sensoryFeedback(.error, trigger: authModel.signInError) { _, error in error != nil }
    }

    private func accountChanged(ready: Bool) async {
        await appLock.accountChanged(ready: ready, freshSignIn: signedInThisLaunch)
        if ready {
            async let checked: Void = environment.appCheck.confirm()
            await environment.push.accountReady()
            await checked
        } else {
            environment.push.accountEnded()
            environment.pictures.reset()
            await environment.notifications.reset()
            await environment.glance.signedOut()
            await environment.episodeAlerts.signedOut()
        }
    }
}

#Preview {
    RootView(environment: PreviewSamples.environment(.signedOut))
}
