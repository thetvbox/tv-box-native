import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxShell
import UIKit

/// Settings laid out like iOS Settings: account, appearance, privacy, members, notifications, support, about, Sign Out, Delete.
struct SettingsView: View {
    let user: AppUser
    let environment: AppEnvironment
    @State private var account: AccountSettingsModel
    @State private var confirmingSignOut = false
    @State private var confirmingDelete = false
    @State private var signingOut = false
    @State private var reporting = false
    @State private var importingHistory = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.authorizationController) private var authorizationController

    init(user: AppUser, environment: AppEnvironment) {
        self.user = user
        self.environment = environment
        _account = State(initialValue: environment.authModel.makeAccountSettingsModel())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AccountHeader(user: user)
                }
                passkeySection
                appearanceSection
                EpisodeSettingsSection(viewing: environment.viewing)
                HistorySettingsSection { importingHistory = true }
                privacySection
                membersSection
                notificationsSection
                SupportSettingsSection(viewing: environment.viewing) { reporting = true }
                aboutSection
                Section {
                    Button(role: .destructive) {
                        confirmingSignOut = true
                    } label: {
                        BusyLabel("Sign Out", isBusy: signingOut)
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
            .accessibilityIdentifier(AccessibilityID.Settings.screen)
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
            .alert("Passkey Added", isPresented: passkeyAdded) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Next time, sign in with Face ID or Touch ID instead of a code.")
            }
            .errorAlert("Something Went Wrong", message: account.errorMessage, dismiss: account.dismissError)
            .sheet(isPresented: $reporting) {
                ProblemReportSheet(user: user, backend: environment.problemReports)
            }
            .sheet(isPresented: $importingHistory) {
                ImportHistoryView(model: environment.data.members.importer(for: user.id))
            }
            .sensoryFeedback(.success, trigger: account.addedPasskey) { _, added in added }
        }
    }

    /// A passkey for this device, made by iOS's own sheet and kept in iCloud Keychain, like the passkey row in an Apple Account.
    private var passkeySection: some View {
        Section {
            Button {
                Task { await account.addPasskey(authorize: PasskeyAuthorizer.registration(using: authorizationController)) }
            } label: {
                BusyLabel("Add a Passkey", systemImage: SettingsViewConstants.passkeySymbol, isBusy: account.isAddingPasskey)
            }
            .disabled(account.isAddingPasskey)
            .accessibilityIdentifier(AccessibilityID.Settings.addPasskey)
        } header: {
            SectionTitle("Sign-In")
        } footer: {
            Text("Sign in with Face ID or Touch ID instead of a code. Your passkey syncs to your other devices through iCloud Keychain.")
                .foregroundStyle(Palette.secondaryText)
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

    private var passkeyAdded: Binding<Bool> {
        Binding(get: { account.addedPasskey }, set: { shown in if !shown { account.dismissAddedPasskey() } })
    }

    private var appearanceSection: some View {
        Section {
            AppearancePicker(store: environment.appearance)
        } header: {
            SectionTitle("Appearance")
        }
    }

    private var privacySection: some View {
        Section {
            Toggle(environment.appLock.biometry.requireTitle, isOn: appLockEnabled)
                .disabled(!environment.appLock.isAvailable)
                .accessibilityIdentifier(AccessibilityID.Settings.appLock)
        } header: {
            SectionTitle("Privacy")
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

    private var membersSection: some View {
        Section {
            NavigationLink {
                BlockedMembersView(
                    blocks: environment.data.members.blocks(for: user.id),
                    directory: environment.data.members.directory(for: user.id)
                )
            } label: {
                Label("Blocked Members", systemImage: LegalConstants.blockedSymbol)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.blockedMembers)
        } header: {
            SectionTitle("Members")
        } footer: {
            Text("You and the people you block don't see each other's activity, and neither of you can follow the other.")
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var notificationsSection: some View {
        Section {
            LabeledContent("Notifications") {
                Text(notificationStatus)
            }
            if environment.push.authorization == .notDetermined || environment.push.authorization == .provisional {
                Button("Turn On Notifications") {
                    Task { await environment.push.turnOn() }
                }
                .accessibilityIdentifier(AccessibilityID.Settings.notifications)
            } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                Button("Notification Settings") { openURL(url) }
                    .accessibilityIdentifier(AccessibilityID.Settings.notifications)
            }
            Toggle("Weekly Friends Recap", isOn: weeklyDigestOn)
                .accessibilityIdentifier(AccessibilityID.Settings.weeklyDigest)
        } header: {
            SectionTitle("Notifications")
        } footer: {
            Text("On Sunday mornings, a note on what the people you follow watched that week.")
                .foregroundStyle(Palette.secondaryText)
        }
        .task { await environment.weeklyDigest.load(userID: user.id) }
        .errorAlert(message: environment.weeklyDigest.errorMessage, dismiss: environment.weeklyDigest.dismissError)
    }

    private var weeklyDigestOn: Binding<Bool> {
        Binding(get: { environment.weeklyDigest.isOn }, set: { on in Task { await environment.weeklyDigest.set(on, userID: user.id) } })
    }

    private var aboutSection: some View {
        Section {
            NavigationLink("What's New") {
                WhatsNewView()
            }
            .accessibilityIdentifier(AccessibilityID.Settings.whatsNew)
            NavigationLink("Credits") {
                CreditsView()
            }
            .accessibilityIdentifier(AccessibilityID.Settings.credits)
            NavigationLink("Terms of Use") {
                TermsOfUseView()
            }
            .accessibilityIdentifier(AccessibilityID.Settings.terms)
            NavigationLink("Privacy Policy") {
                PrivacyPolicyView()
            }
            .accessibilityIdentifier(AccessibilityID.Settings.privacy)
            if let contact = LegalConstants.contactURL {
                Link(destination: contact) {
                    LabeledContent("Contact the Developer") {
                        Image(systemName: LegalConstants.contactSymbol)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.Settings.contact)
            }
            LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: SettingsViewConstants.versionKey) as? String ?? "")
        } header: {
            SectionTitle("About")
        }
    }

    private var notificationStatus: LocalizedStringKey {
        switch environment.push.authorization {
        case .authorized: return "On"
        case .provisional: return "Delivered Quietly"
        case .denied, .notDetermined: return "Off"
        }
    }

    private var appLockEnabled: Binding<Bool> {
        Binding(get: { environment.appLock.isEnabled }, set: { enabled in Task { await environment.appLock.setEnabled(enabled) } })
    }
}

#Preview {
    SettingsView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
}
