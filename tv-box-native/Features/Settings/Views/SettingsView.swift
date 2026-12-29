import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxProfile
import TVBoxRecap
import TVBoxShell

/// Settings laid out like iOS Settings: you, privacy and security, notifications, how the app looks, your history, support, and leaving.
struct SettingsView: View {
    let user: AppUser
    let environment: AppEnvironment
    @State private var account: AccountSettingsModel
    @State private var passkeys: PasskeysModel
    @State private var editingProfile = false
    @State private var confirmingSignOut = false
    @State private var confirmingDelete = false
    @State private var signingOut = false
    @State private var reporting = false
    @State private var importingHistory = false
    @State private var recap: RecapModel?
    @Environment(\.dismiss) private var dismiss

    init(user: AppUser, environment: AppEnvironment) {
        self.user = user
        self.environment = environment
        _account = State(initialValue: environment.authModel.makeAccountSettingsModel())
        _passkeys = State(initialValue: environment.authModel.makePasskeysModel { stillWorking in
            await PasskeySignals.stillWorking(stillWorking, for: user.id)
        })
    }

    var body: some View {
        @Bindable var routes = environment.routes
        NavigationStack(path: $routes.settingsPath) {
            Form {
                Section { AccountCard(user: user) { editingProfile = true } }
                privacySection
                Section { notificationsRow }
                appearanceSection
                EpisodeSettingsSection(viewing: environment.viewing)
                HistorySettingsSection(
                    reviewYear: profile.reviewYear,
                    onReview: { recap = profile.yearInReview(opening: profile.reviewYear) },
                    onImport: { importingHistory = true }
                )
                SupportSettingsSection(viewing: environment.viewing) { reporting = true }
                AboutSettingsSection()
                Section {
                    Button(role: .destructive) {
                        confirmingSignOut = true
                    } label: {
                        BusyLabel(isBusy: signingOut) { Text("Sign Out") }
                    }
                    .disabled(signingOut)
                    .accessibilityIdentifier(AccessibilityID.Settings.signOut)
                }
                deleteSection
            }
            .disabled(account.isDeleting)
            .overlay {
                if account.isDeleting {
                    ProgressView("Deleting Account…")
                        .padding(Metrics.spacingLarge)
                        .adaptiveGlass(in: .rect(cornerRadius: SettingsViewConstants.progressCornerRadius))
                }
            }
            .interactiveDismissDisabled(account.isDeleting || signingOut)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
            .confirmationDialog("Sign out of TV Box?", isPresented: $confirmingSignOut, titleVisibility: .visible) {
                Button("Sign Out", role: .destructive) { signOut() }
            }
            .confirmationDialog("Delete Your Account?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete Account", role: .destructive) { deleteAccount() }
                    .accessibilityIdentifier(AccessibilityID.Settings.confirmDelete)
            } message: {
                Text("Your ratings, lists, follows, and history are deleted everywhere, the website included. This can't be undone.")
            }
            .errorAlert("Something Went Wrong", message: account.errorMessage, dismiss: account.dismissError)
            .navigationDestination(for: SettingsPage.self, destination: page)
            .sheet(isPresented: $editingProfile) {
                EditProfileView(user: user, environment: environment)
            }
            .sheet(isPresented: $reporting) {
                ProblemReportSheet(user: user, backend: environment.problemReports)
            }
            .sheet(isPresented: $importingHistory) {
                ImportHistoryView(model: environment.data.members.importer(for: user.id, artwork: environment.images))
            }
            .fullScreenCover(item: $recap) { recap in
                RecapView(model: recap)
            }
            .task { await profile.load() }
            .task { await passkeys.load() }
        }
    }

    /// The profile's own rows, already read, so Year in Review opens from here at once too.
    private var profile: ProfileModel {
        environment.data.members.profile(for: user.id)
    }

    @ViewBuilder private func page(_ page: SettingsPage) -> some View {
        switch page {
        case .sharing: SharingSettingsView(user: user, members: environment.data.members)
        case .passkeys: PasskeySettingsView(model: passkeys)
        case .notifications: NotificationSettingsView(user: user, environment: environment)
        }
    }

    private var deleteSection: some View {
        Section {
            Button("Delete Account", role: .destructive) { confirmingDelete = true }
                .accessibilityIdentifier(AccessibilityID.Settings.deleteAccount)
        } footer: {
            Text("Deletes your account and everything in it from TV Box, on the web too.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    /// Takes this device off push first, so nothing arrives for an account that's gone, then ends the session.
    private func signOut() {
        signingOut = true
        Task {
            await environment.push.signOut()
            await environment.authModel.signOut()
            signingOut = false
        }
    }

    /// The server deletes the account and its push devices; once it has, this device stops pushing and signs out.
    private func deleteAccount() {
        Task {
            await account.deleteAccount()
            if account.errorMessage == nil { environment.push.accountEnded() }
        }
    }

    private var appearanceSection: some View {
        Section {
            AppearancePicker(store: environment.appearance)
        } header: {
            SectionTitle("Appearance")
        }
    }

    /// Who sees what you watch, then what keeps anyone else out.
    private var privacySection: some View {
        Section {
            NavigationLink(value: SettingsPage.sharing) {
                SettingsLabel("Who Sees What You Watch", symbol: SettingsViewConstants.Symbol.sharing, tint: .blue)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.sharing)
            row("Passkeys", status: passkeys.isOn.map { $0 ? "On" : "Off" }, symbol: SettingsViewConstants.Symbol.passkey, page: .passkeys)
                .accessibilityIdentifier(AccessibilityID.Settings.passkeys)
            Toggle(isOn: appLockEnabled) {
                SettingsLabel(environment.appLock.biometry.requireTitle, symbol: environment.appLock.biometry.symbol, tint: .green)
            }
            .disabled(!environment.appLock.isAvailable)
            .accessibilityIdentifier(AccessibilityID.Settings.appLock)
        } header: {
            SectionTitle("Privacy & Security")
        } footer: {
            Group {
                if environment.appLock.isAvailable {
                    Text("TV Box asks for it each time you open the app, and hides your shows in the app switcher.")
                } else {
                    Text("Set a passcode for this iPhone in the Settings app to lock TV Box.")
                }
            }
            .foregroundStyle(Palette.secondaryText)
        }
    }

    private var notificationsRow: some View {
        row(
            "Notifications", status: environment.push.authorization.status, symbol: SettingsViewConstants.Symbol.notifications, tint: .red,
            page: .notifications
        )
        .accessibilityIdentifier(AccessibilityID.Settings.notificationsPage)
    }

    /// A row that opens a page and says how things stand there.
    private func row(
        _ title: LocalizedStringKey, status: LocalizedStringKey?, symbol: String, tint: Color = .gray, page: SettingsPage
    ) -> some View {
        NavigationLink(value: page) {
            LabeledContent {
                if let status { Text(status).foregroundStyle(Palette.secondaryText) }
            } label: {
                SettingsLabel(title, symbol: symbol, tint: tint)
            }
        }
    }

    private var appLockEnabled: Binding<Bool> {
        Binding(get: { environment.appLock.isEnabled }, set: { enabled in Task { await environment.appLock.setEnabled(enabled) } })
    }
}

#Preview {
    SettingsView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
}
