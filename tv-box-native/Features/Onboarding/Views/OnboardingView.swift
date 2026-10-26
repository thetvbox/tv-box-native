import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// One full-screen card per step, with a capsule progress row; required steps can't be skipped.
struct OnboardingView: View {
    @State private var model: OnboardingModel

    init(user: AppUser, missingSteps: [OnboardingStep], profileBackend: ProfileBackend, authModel: AuthModel) {
        _model = State(
            initialValue: OnboardingModel(user: user, missingSteps: missingSteps, backend: profileBackend) {
                await authModel.resolveAccount()
            }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingExtraLarge) {
                progressRow
                    .padding(.top, Metrics.spacingTiny)

                VStack(spacing: Metrics.spacingMedium) {
                    Text(title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier(AccessibilityID.Onboarding.title)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .multilineTextAlignment(.center)

                    stepContent
                }
                .frame(maxWidth: Metrics.formMaxWidth)

                if let message = model.errorMessage {
                    ErrorText(message: message)
                        .accessibilityIdentifier(AccessibilityID.Form.error)
                }

                actions
                    .frame(maxWidth: Metrics.formMaxWidth)
            }
            .padding(.horizontal, Metrics.spacingLarge)
        }
        .scrollDismissesKeyboard(.interactively)
        .motionSensitiveAnimation(value: model.stepIndex)
    }

    private var progressRow: some View {
        HStack(spacing: Metrics.progressCapsuleSpacing) {
            ForEach(model.steps.indices, id: \.self) { index in
                Capsule()
                    .fill(index <= model.stepIndex ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary))
                    .frame(height: Metrics.progressCapsuleHeight)
            }
        }
        .frame(minHeight: Metrics.minimumTapTarget)
        .accessibilityRepresentation {
            ProgressView(value: Double(model.stepIndex + 1), total: Double(model.steps.count))
                .accessibilityLabel("Step \(model.stepIndex + 1) of \(model.steps.count)")
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch model.currentStep {
        case .name:
            GlassEffectContainer(spacing: Metrics.spacingSmall) {
                VStack(spacing: Metrics.spacingSmall) {
                    field("First name", text: $model.firstName, contentType: .givenName, limit: OnboardingConstants.maxNameLength)
                        .accessibilityIdentifier(AccessibilityID.Onboarding.firstName)
                    field("Last name", text: $model.lastName, contentType: .familyName, limit: OnboardingConstants.maxNameLength)
                        .accessibilityIdentifier(AccessibilityID.Onboarding.lastName)
                }
            }
        case .birthday:
            DatePicker("Birthday", selection: birthdayBinding, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .accessibilityIdentifier(AccessibilityID.Onboarding.birthdayPicker)
        case .displayName:
            field("Display name", text: $model.displayName, contentType: .nickname, limit: OnboardingConstants.maxDisplayNameLength)
                .accessibilityIdentifier(AccessibilityID.Onboarding.displayName)
        }
    }

    private var birthdayBinding: Binding<Date> {
        Binding(get: { model.birthday }, set: { model.pickBirthday($0) })
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>, contentType: UITextContentType, limit: Int) -> some View {
        TextField(title, text: Binding(get: { text.wrappedValue }, set: { text.wrappedValue = String($0.prefix(limit)) }))
            .textContentType(contentType)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .glassField()
    }

    private var actions: some View {
        VStack(spacing: Metrics.spacingSmall) {
            GlassActionButton(title: model.isLastStep ? "Finish" : "Continue", style: .prominent) {
                Task { await model.advance() }
            }
            .disabled(!model.canContinue)
            .accessibilityIdentifier(AccessibilityID.Onboarding.advance)

            if !model.currentStep.isRequired {
                GlassActionButton(title: "Skip") {
                    Task { await model.skip() }
                }
                .disabled(model.isSaving)
                .accessibilityIdentifier(AccessibilityID.Onboarding.skip)
            }

            if model.canGoBack {
                SecondaryTextButton(title: "Back") { model.goBack() }
                    .accessibilityIdentifier(AccessibilityID.Onboarding.back)
            }
        }
    }

    private var title: LocalizedStringKey {
        switch model.currentStep {
        case .name: "What should we call you?"
        case .birthday: "When's your birthday?"
        case .displayName: "Pick a display name"
        }
    }

    private var subtitle: LocalizedStringKey {
        switch model.currentStep {
        case .name: "Your first and last name."
        case .birthday: "We use this to confirm your age. It stays private."
        case .displayName: "Optional. Shown on your profile instead of your first name."
        }
    }
}

#Preview {
    OnboardingView(
        user: .sample(firstName: nil, lastName: nil, profileCompletedAt: nil),
        missingSteps: [.name, .birthday],
        profileBackend: OfflineBackend(scenario: .onboarding),
        authModel: AuthModel()
    )
}
