import SwiftUI
import TVBoxAuth
import TVBoxDesignSystem

/// A form for the username, checked as you type, with Create in the toolbar.
struct CreateAccountView: View {
    @Bindable var model: AccountSetupModel
    @FocusState private var focused: Bool

    var body: some View {
        Form {
            Section {
                TextField("Username", text: $model.username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit { create() }
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.usernameField)
                    .task(id: model.username) { await model.checkAvailability() }
            } header: {
                SectionTitle("Username")
            } footer: {
                VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                    UsernameAvailabilityLabel(availability: model.availability)
                    if let error = model.errorMessage {
                        ErrorText(message: error, alignment: .leading)
                            .accessibilityIdentifier(AccessibilityID.Form.error)
                    }
                }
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
        .onAppear { focused = true }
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
