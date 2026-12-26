import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// Asks an older account for the birthday it never gave, one page like iOS's own setup.
struct OnboardingView: View {
    @State private var model: OnboardingModel
    @Environment(\.dynamicTypeSize) private var typeSize
    private let authModel: AuthModel

    init(user: AppUser, profileBackend: ProfileBackend, authModel: AuthModel) {
        self.authModel = authModel
        _model = State(initialValue: OnboardingModel(user: user, backend: profileBackend) { await authModel.resolveAccount() })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Metrics.spacingLarge) {
                    Image(systemName: OnboardingViewConstants.Symbol.birthday)
                        .font(.system(size: OnboardingViewConstants.symbolSize))
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                        .padding(.top, Metrics.spacingScreenTop)
                    VStack(spacing: Metrics.spacingXSmall) {
                        Text("When's your birthday?")
                            .font(.title.bold())
                            .accessibilityIdentifier(AccessibilityID.Onboarding.title)
                            .accessibilityAddTraits(.isHeader)
                        Text("We use this to confirm your age. It stays private.")
                            .foregroundStyle(Palette.secondaryText)
                    }
                    .multilineTextAlignment(.center)
                    BirthdayWheel(birthday: model.birthday, onPick: model.pickBirthday)
                    if typeSize.isAccessibilitySize { finish }
                }
                .frame(maxWidth: Metrics.formMaxWidth)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Metrics.spacingLarge)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            // At the largest text sizes Continue follows the wheel instead of covering it.
            .adaptiveBottomBar {
                if !typeSize.isAccessibilitySize { finish }
            }
            .toolbar {
                // A way back to the sign-in screen for anyone who signed in with the wrong account, in the system's overflow menu.
                AdaptiveOverflowMenu {
                    Button("Sign Out", systemImage: OnboardingViewConstants.Symbol.signOut, role: .destructive) {
                        Task { await authModel.signOut() }
                    }
                }
            }
        }
    }

    private var finish: some View {
        FormAction(title: "Continue", error: model.errorMessage, isBusy: model.isSaving) {
            Task { await model.finish() }
        }
    }
}

#Preview {
    OnboardingView(
        user: .sample(firstName: nil, lastName: nil, profileCompletedAt: nil),
        profileBackend: OfflineBackend(scenario: .onboarding),
        authModel: AuthModel()
    )
}
