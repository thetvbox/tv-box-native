import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// The one screen a new sign-in gets: a username, a name, and a birthday together, Create in the toolbar and Cancel back out.
struct CreateAccountView: View {
    @Bindable var model: AccountSetupModel
    let onLinkExisting: () -> Void
    let onCancel: () -> Void
    @FocusState private var field: Field?

    private enum Field {
        case username, first, last, display
    }

    var body: some View {
        Form {
            usernameSection
            nameSection
            birthdaySection
            if let error = model.errorMessage {
                Section {
                    ErrorText(message: error, alignment: .leading)
                        .accessibilityIdentifier(AccessibilityID.Form.error)
                }
            }
            existingAccountSection
        }
        .navigationTitle("Create Your Account")
        .toolbar { toolbar }
        .sensoryFeedback(trigger: model.availability) { _, new in
            switch new {
            case .available: .success
            case .taken: .warning
            default: nil
            }
        }
        // Here, not on the field: a form drops rows scrolled out of view, which would cancel a check halfway.
        .task(id: model.username) { await model.checkAvailability() }
        .task { await model.loadLogin() }
        .onAppear { field = .username }
    }

    private var usernameSection: some View {
        Section {
            TextField("Username", text: $model.username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($field, equals: .username)
                .onSubmit { field = .first }
                .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameField)
        } header: {
            SectionTitle("Username")
        } footer: {
            UsernameAvailabilityLabel(availability: model.availability)
        }
    }

    private var nameSection: some View {
        Section {
            nameField("First Name", text: $model.firstName, contentType: .givenName, focus: .first, next: .last)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.firstName)
            nameField("Last Name", text: $model.lastName, contentType: .familyName, focus: .last, next: .display)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.lastName)
            nameField("Display Name", text: $model.displayName, contentType: .nickname, focus: .display, next: nil)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.displayName)
        } header: {
            SectionTitle("Name")
        } footer: {
            Text("A display name is optional. It shows on your profile instead of your first name.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var birthdaySection: some View {
        Section {
            // A compact picker as in Contacts, beside our own label, which grows on iOS 26 and leaves the picker its own control.
            AdaptiveStack {
                Text("Birthday")
                Spacer(minLength: 0)
                DatePicker("Birthday", selection: birthdayBinding, in: ...Date.now, displayedComponents: .date)
                    .labelsHidden()
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.birthdayPicker)
            }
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

    /// Which sign-in this is, the way Apple's own account screens say so, with a relay address shown as it is.
    private var signedInNote: LocalizedStringKey {
        guard let email = model.login?.email else {
            return "You're signed in with Apple. If you already use TV Box another way, connect this sign-in to that account."
        }
        return "You're signed in as \(email). If you already use TV Box with another email, connect this sign-in to that account."
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", role: .cancel, action: onCancel)
                .disabled(model.isBusy)
                .accessibilityIdentifier(AccessibilityID.AccountSetup.cancel)
        }
        ToolbarItem(placement: .confirmationAction) {
            if model.isBusy {
                ProgressView()
            } else {
                ConfirmButton(Text("Create"), action: create)
                    .disabled(!model.canCreate)
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.createSubmit)
            }
        }
    }

    private var birthdayBinding: Binding<Date> {
        Binding(get: { model.birthday }, set: { model.pickBirthday($0) })
    }

    /// A name field cut off at its stored limit, moving on to the next field from the keyboard.
    private func nameField(
        _ title: LocalizedStringKey,
        text: Binding<String>,
        contentType: UITextContentType,
        focus: Field,
        next: Field?
    ) -> some View {
        let limit = focus == .display ? OnboardingConstants.maxDisplayNameLength : OnboardingConstants.maxNameLength
        return TextField(title, text: Binding(get: { text.wrappedValue }, set: { text.wrappedValue = String($0.prefix(limit)) }))
            .textContentType(contentType)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .submitLabel(next == nil ? .done : .next)
            .focused($field, equals: focus)
            .onSubmit { field = next }
    }

    private func create() {
        guard model.canCreate else { return }
        field = nil
        Task { await model.createAccount() }
    }
}

#Preview {
    NavigationStack {
        CreateAccountView(model: AuthModel().makeAccountSetupModel(), onLinkExisting: {}, onCancel: {})
    }
}
