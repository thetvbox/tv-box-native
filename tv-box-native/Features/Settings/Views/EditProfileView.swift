import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxOnboarding
import TVBoxSocial

/// The one place a member changes how they look to others: their picture, names, and username, shown as they'll look while they type.
struct EditProfileView: View {
    let user: AppUser
    let pictures: MemberPictures
    @State private var model: ProfileEditorModel
    @State private var changingPicture = false
    @State private var confirmingDiscard = false
    @State private var saved = false
    @FocusState private var field: Field?
    @Environment(\.dismiss) private var dismiss

    private enum Field {
        case first, last, username, display
    }

    init(user: AppUser, environment: AppEnvironment) {
        self.user = user
        pictures = environment.pictures
        _model = State(initialValue: environment.authModel.makeProfileEditor(for: user, backend: environment.profileBackend) { saved in
            environment.pictures.renamed(from: user.username, to: saved.username)
            if saved.username != user.username { await PasskeySignals.renamed(user.id, to: saved.username) }
        })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { header }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                nameSection
                usernameSection
                displaySection
            }
            .disabled(model.isSaving)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .errorAlert(message: model.errorMessage, dismiss: model.dismissError)
        }
        .sheet(isPresented: $changingPicture) { PictureSheet(user: user, pictures: pictures) }
        .interactiveDismissDisabled(model.isChanged || model.isSaving)
        // Here, not on the field: a form drops rows scrolled out of view, which would cancel a check halfway.
        .task(id: model.username) { await model.checkUsername() }
        .sensoryFeedback(.success, trigger: saved)
    }

    private var header: some View {
        VStack(spacing: Metrics.spacingMedium) {
            OwnPicture(user: user) { changingPicture = true }
            VStack(spacing: Metrics.spacingTiny) {
                Text(PersonName(model.preview).full)
                    .font(.title2.weight(.bold))
                Text(verbatim: "@\(model.preview.username)")
                    .textRole(.rowDetail)
            }
            .contentTransition(.opacity)
            .motionSensitiveAnimation(.snappy, value: model.preview)
            .accessibilityElement(children: .combine)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Metrics.spacingXSmall)
    }

    private var nameSection: some View {
        Section {
            name("First Name", text: $model.first, contentType: .givenName, focus: .first, next: .last)
                .accessibilityIdentifier(AccessibilityID.EditProfile.first)
            name("Last Name", text: $model.last, contentType: .familyName, focus: .last, next: .username)
                .accessibilityIdentifier(AccessibilityID.EditProfile.last)
        } header: {
            SectionTitle("Name")
        } footer: {
            Text("People who follow you see both. Anyone else sees only your first name.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var usernameSection: some View {
        Section {
            TextField("Username", text: $model.username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($field, equals: .username)
                .onSubmit { field = .display }
                .accessibilityIdentifier(AccessibilityID.EditProfile.username)
            if let alternative = model.alternative {
                Button("Use \(alternative)", action: model.takeAlternative)
                    .accessibilityIdentifier(AccessibilityID.AccountSetup.alternative)
            }
        } header: {
            SectionTitle("Username")
        } footer: {
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                if let error = model.checkError {
                    ErrorText(message: error)
                } else if model.availability != .idle {
                    UsernameAvailabilityLabel(availability: model.availability)
                }
                Group {
                    if model.changesUsername {
                        Text("Links with your old username keep opening your profile for 30 days.")
                    } else {
                        Text("Friends can find you by it, and it's in your link.")
                    }
                }
                .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var displaySection: some View {
        Section {
            name("Display Name", text: $model.display, contentType: .nickname, focus: .display, next: nil)
                .accessibilityIdentifier(AccessibilityID.EditProfile.display)
        } header: {
            SectionTitle("Home Greeting")
        } footer: {
            Text("Only you see this. Leave it empty to be greeted by your first name.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    /// A name field moving on to the next field from the keyboard.
    private func name(
        _ title: LocalizedStringKey, text: Binding<String>, contentType: UITextContentType, focus: Field, next: Field?
    ) -> some View {
        let limit = focus == .display ? OnboardingConstants.maxDisplayNameLength : OnboardingConstants.maxNameLength
        return NameField(title: title, text: text, contentType: contentType, limit: limit)
            .submitLabel(next == nil ? .done : .next)
            .focused($field, equals: focus)
            .onSubmit { field = next }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CancelButton {
                if model.isChanged { confirmingDiscard = true } else { dismiss() }
            }
            .disabled(model.isSaving)
            .accessibilityIdentifier(AccessibilityID.EditProfile.cancel)
            .confirmationDialog("Discard Your Changes?", isPresented: $confirmingDiscard, titleVisibility: .visible) {
                Button("Discard Changes", role: .destructive) { dismiss() }
                    .accessibilityIdentifier(AccessibilityID.EditProfile.discard)
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            if model.isSaving {
                ProgressView()
            } else {
                ConfirmButton(Text("Save"), action: save)
                    .disabled(!model.canSave)
                    .accessibilityIdentifier(AccessibilityID.EditProfile.save)
            }
        }
    }

    private func save() {
        field = nil
        Task {
            guard await model.save() else { return }
            saved = true
            dismiss()
        }
    }
}

#Preview {
    EditProfileView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
}
