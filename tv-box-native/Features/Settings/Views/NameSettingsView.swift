import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding

/// The member's names, laid out and saved as Contacts does it.
struct NameSettingsView: View {
    @State private var model: ProfileNamesModel
    @FocusState private var field: Field?
    @Environment(\.dismiss) private var dismiss

    private enum Field {
        case first, last, display
    }

    init(user: AppUser, backend: ProfileBackend, onSaved: @escaping (AppUser) -> Void) {
        _model = State(initialValue: ProfileNamesModel(user: user, backend: backend, onSaved: onSaved))
    }

    var body: some View {
        Form {
            Section {
                name("First Name", text: $model.first, contentType: .givenName, focus: .first, next: .last)
                    .accessibilityIdentifier(AccessibilityID.NameSettings.first)
                name("Last Name", text: $model.last, contentType: .familyName, focus: .last, next: .display)
                    .accessibilityIdentifier(AccessibilityID.NameSettings.last)
            }
            Section {
                name("Display Name", text: $model.display, contentType: .nickname, focus: .display, next: nil)
                    .accessibilityIdentifier(AccessibilityID.NameSettings.display)
            } footer: {
                FormFooter(
                    text: """
                    All of these are optional. People who follow you see your first and last name, and anyone else only your \
                    first. Home greets you by your display name, or else your first name.
                    """,
                    error: model.errorMessage
                )
            }
        }
        .navigationTitle("Name")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                if model.isSaving {
                    ProgressView()
                } else {
                    ConfirmButton(Text("Save"), action: save)
                        .disabled(!model.canSave)
                        .accessibilityIdentifier(AccessibilityID.NameSettings.save)
                }
            }
        }
    }

    /// A name field moving on to the next field from the keyboard.
    private func name(
        _ title: LocalizedStringKey,
        text: Binding<String>,
        contentType: UITextContentType,
        focus: Field,
        next: Field?
    ) -> some View {
        let limit = focus == .display ? OnboardingConstants.maxDisplayNameLength : OnboardingConstants.maxNameLength
        return NameField(title: title, text: text, contentType: contentType, limit: limit)
            .submitLabel(next == nil ? .done : .next)
            .focused($field, equals: focus)
            .onSubmit { field = next }
    }

    private func save() {
        Task {
            if await model.save() { dismiss() }
        }
    }
}

#Preview {
    NavigationStack {
        NameSettingsView(user: PreviewSamples.user, backend: PreviewSamples.environment(.ready).profileBackend) { _ in }
    }
}
