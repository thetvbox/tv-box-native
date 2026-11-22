import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// A form for the username, checked as you type, and the invite code, with Create in the toolbar.
struct CreateAccountView: View {
    @Bindable var model: AccountSetupModel
    @FocusState private var field: Field?

    private enum Field {
        case username
        case invite
    }

    var body: some View {
        Form {
            Section {
                TextField("Username", text: $model.username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($field, equals: .username)
                    .onSubmit { field = .invite }
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameField)
                    .task(id: model.username) { await model.checkAvailability() }
            } header: {
                SectionTitle("Username")
            } footer: {
                UsernameAvailabilityLabel(availability: model.availability)
            }
            Section {
                TextField("Invite code", text: $model.inviteCode)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($field, equals: .invite)
                    .onSubmit { create() }
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.inviteField)
            } header: {
                SectionTitle("Invite Code")
            } footer: {
                FormFooter(text: "TV Box is invite-only for now. Ask a member for a code.", error: model.errorMessage)
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if model.isBusy {
                    ProgressView()
                } else {
                    Button("Create", action: create)
                        .disabled(!model.canCreate)
                        .accessibilityIdentifier(AccessibilityID.AccountSetup.createSubmit)
                }
            }
        }
        .sensoryFeedback(trigger: model.availability) { _, new in
            switch new {
            case .available: .success
            case .taken: .warning
            default: nil
            }
        }
        .onAppear { field = .username }
    }

    private func create() {
        guard model.canCreate else { return }
        Task { await model.createAccount() }
    }
}

#Preview {
    NavigationStack {
        CreateAccountView(model: AuthModel().makeAccountSetupModel())
            .navigationTitle("Create Account")
    }
}
