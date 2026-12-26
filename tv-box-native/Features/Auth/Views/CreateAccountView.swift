import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// The one screen a new sign-in gets: a username already filled in when it can be, a birthday, and Create Account within reach.
struct CreateAccountView: View {
    @Bindable var model: AccountSetupModel
    let onLinkExisting: () -> Void
    let onCancel: () -> Void
    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Form {
            usernameSection
            birthdaySection
            // At the largest text sizes the button follows the questions instead of covering them.
            if typeSize.isAccessibilitySize {
                Section { create }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            existingAccountSection
        }
        .scrollDismissesKeyboard(.interactively)
        .adaptiveBottomBar {
            if !typeSize.isAccessibilitySize { create }
        }
        .navigationTitle("Create Account")
        // A large title at the largest text sizes is wider than a small phone.
        .navigationBarTitleDisplayMode(typeSize.isAccessibilitySize ? .inline : .large)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", role: .cancel, action: onCancel)
                    .disabled(model.isBusy)
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.cancel)
            }
        }
        .sensoryFeedback(trigger: model.availability) { _, new in
            switch new {
            case .available: .success
            case .taken: .warning
            default: nil
            }
        }
        // Here, not on the field: a form drops rows scrolled out of view, which would cancel a check halfway.
        .task(id: model.username) { await model.checkAvailability() }
        .task {
            await model.loadLogin()
            // The keyboard comes up only when there's something to type.
            if model.username.isEmpty { isTyping = true }
        }
    }

    private var usernameSection: some View {
        Section {
            TextField("Username", text: $model.username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameField)
            if let alternative = model.alternative {
                Button("Use \(alternative)", action: model.takeAlternative)
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.alternative)
            }
        } header: {
            SectionTitle("Username")
        } footer: {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                UsernameAvailabilityLabel(availability: model.availability)
                Text(nameNote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var birthdaySection: some View {
        Section {
            BirthdayWheel(birthday: model.birthday, onPick: model.pickBirthday)
        } header: {
            SectionTitle("Birthday")
        } footer: {
            Text("Your birthday confirms you're \(AgePolicy.minimumAge) or older. It stays private.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    /// For someone who already uses TV Box under another email or Apple ID: connect this sign-in to that account instead.
    private var existingAccountSection: some View {
        Section {
            Button("I Already Have an Account", action: onLinkExisting)
                .disabled(model.isBusy)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.link)
        } footer: {
            Text(signedInNote)
                .foregroundStyle(Palette.secondaryText)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.signedInAs)
        }
    }

    private var create: some View {
        FormAction(title: "Create Account", error: model.errorMessage, isBusy: model.isBusy) {
            isTyping = false
            Task { await model.createAccount() }
        }
    }

    /// What friends will see, and where to change it.
    private var nameNote: LocalizedStringKey {
        guard let name = model.sharedName.full else {
            return "This is how friends find you. You can add your name in Settings."
        }
        return "Your profile will say \(name). You can change that in Settings."
    }

    /// Which sign-in this is, the way Apple's own account screens say so, with a relay address shown as it is.
    private var signedInNote: LocalizedStringKey {
        guard let email = model.login?.email else { return "You're signed in with Apple." }
        return "You're signed in as \(email)."
    }
}

#Preview {
    NavigationStack {
        CreateAccountView(model: AuthModel().makeAccountSetupModel(), onLinkExisting: {}, onCancel: {})
    }
}
