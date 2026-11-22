import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding
import UIKit

/// One page per step like iOS's own setup: a symbol, the question, grouped fields, and Continue above the keyboard.
struct OnboardingView: View {
    @State private var model: OnboardingModel
    @FocusState private var field: Field?
    @Environment(\.dynamicTypeSize) private var typeSize
    private let authModel: AuthModel

    private enum Field {
        case first
        case last
        case display
    }

    init(user: AppUser, missingSteps: [OnboardingStep], profileBackend: ProfileBackend, authModel: AuthModel) {
        self.authModel = authModel
        _model = State(
            initialValue: OnboardingModel(user: user, missingSteps: missingSteps, backend: profileBackend) {
                await authModel.resolveAccount()
            }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(spacing: Metrics.spacingLarge) {
                        page
                            .id(model.stepIndex)
                            .transition(
                                .asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity)
                            )
                            .frame(maxWidth: Metrics.formMaxWidth)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, Metrics.spacingLarge)
                        if typeSize.isAccessibilitySize { actions }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Color(uiColor: .systemGroupedBackground))
                // At the largest text sizes Continue follows the fields instead of covering them.
                .safeAreaInset(edge: .bottom) {
                    if !typeSize.isAccessibilitySize { actions }
                }
                // Once the keyboard is up, the fields scroll into view above it and Continue, and the symbol scrolls away.
                .task {
                    for await _ in NotificationCenter.default.notifications(named: UIResponder.keyboardDidShowNotification) {
                        withAnimation(.smooth) { scroller.scrollTo(OnboardingViewConstants.fieldsID, anchor: .bottom) }
                    }
                }
            }
            .toolbar { toolbar }
            .motionSensitiveAnimation(.snappy, value: model.stepIndex)
            .sensoryFeedback(.selection, trigger: model.stepIndex)
            .onAppear { focusFirstField() }
            .onChange(of: model.stepIndex) { focusFirstField() }
        }
    }

    private var page: some View {
        VStack(spacing: Metrics.spacingLarge) {
            Image(systemName: symbol)
                .font(.system(size: OnboardingViewConstants.symbolSize))
                .foregroundStyle(Palette.accent)
                .symbolEffect(.bounce, value: model.stepIndex)
                .accessibilityHidden(true)
                .padding(.top, Metrics.spacingScreenTop)
            VStack(spacing: Metrics.spacingXSmall) {
                Text("Step \(model.stepIndex + 1) of \(model.steps.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                Text(title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AccessibilityID.Onboarding.title)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
            }
            stepContent
                .id(OnboardingViewConstants.fieldsID)
            if let message = model.errorMessage {
                ErrorText(message: message)
                    .accessibilityIdentifier(AccessibilityID.Form.error)
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch model.currentStep {
        case .name:
            FieldGroup {
                field("First name", text: $model.firstName, contentType: .givenName, limit: OnboardingConstants.maxNameLength)
                    .focused($field, equals: .first)
                    .submitLabel(.next)
                    .onSubmit { field = .last }
                    .accessibilityIdentifier(AccessibilityID.Onboarding.firstName)
                Divider()
                field("Last name", text: $model.lastName, contentType: .familyName, limit: OnboardingConstants.maxNameLength)
                    .focused($field, equals: .last)
                    .submitLabel(.continue)
                    .onSubmit(advanceIfPossible)
                    .accessibilityIdentifier(AccessibilityID.Onboarding.lastName)
            }
        case .birthday:
            DatePicker("Birthday", selection: birthdayBinding, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .accessibilityIdentifier(AccessibilityID.Onboarding.birthdayPicker)
        case .displayName:
            FieldGroup {
                field("Display name", text: $model.displayName, contentType: .nickname, limit: OnboardingConstants.maxDisplayNameLength)
                    .focused($field, equals: .display)
                    .submitLabel(.done)
                    .onSubmit(advanceIfPossible)
                    .accessibilityIdentifier(AccessibilityID.Onboarding.displayName)
            }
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
            .padding(OnboardingViewConstants.fieldInset)
    }

    private var actions: some View {
        VStack(spacing: Metrics.spacingXSmall) {
            GlassActionButton(
                title: model.isLastStep ? "Finish" : "Continue",
                style: .prominent,
                isBusy: model.isSaving,
                action: advanceIfPossible
            )
            .disabled(!model.canContinue)
            .accessibilityIdentifier(AccessibilityID.Onboarding.advance)
            if !model.currentStep.isRequired {
                SecondaryTextButton(title: "Skip") {
                    Task { await model.skip() }
                }
                .disabled(model.isSaving)
                .accessibilityIdentifier(AccessibilityID.Onboarding.skip)
            }
        }
        .frame(maxWidth: Metrics.formMaxWidth)
        .padding(.horizontal, Metrics.spacingLarge)
        .padding(.bottom, Metrics.spacingSmall)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if model.canGoBack {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back", systemImage: OnboardingViewConstants.Symbol.back) { model.goBack() }
                    .accessibilityIdentifier(AccessibilityID.Onboarding.back)
            }
        }
        // A way back to the sign-in screen for anyone who signed in with the wrong account, tucked in More like Mail's.
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: OnboardingViewConstants.Symbol.more) {
                Button("Sign Out", role: .destructive) { Task { await authModel.signOut() } }
                    .accessibilityIdentifier(AccessibilityID.Onboarding.signOut)
            }
            .accessibilityIdentifier(AccessibilityID.Onboarding.more)
        }
    }

    private func advanceIfPossible() {
        guard model.canContinue else { return }
        Task { await model.advance() }
    }

    private func focusFirstField() {
        switch model.currentStep {
        case .name: field = .first
        case .birthday: field = nil
        case .displayName: field = .display
        }
    }

    private var symbol: String {
        switch model.currentStep {
        case .name: OnboardingViewConstants.Symbol.name
        case .birthday: OnboardingViewConstants.Symbol.birthday
        case .displayName: OnboardingViewConstants.Symbol.displayName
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

/// Text fields stacked in one rounded group with hairlines between them, the way iOS groups related fields.
private struct FieldGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: Metrics.controlCornerRadius))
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
