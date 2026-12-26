import AuthenticationServices
import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxProfile
import TVBoxRecap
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
    @State private var recap: RecapModel?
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
                    NavigationLink("Name") {
                        NameSettingsView(user: user, backend: environment.profileBackend, onSaved: environment.authModel.renamed)
                    }
                    .accessibilityIdentifier(AccessibilityID.Settings.name)
                }
                passkeySection
                appearanceSection
                EpisodeSettingsSection(viewing: environment.viewing)
                HistorySettingsSection(
                    reviewYear: profile.reviewYear,
                    onReview: { recap = profile.yearInReview(opening: profile.reviewYear) },
                    onImport: { importingHistory = true }
                )
                privacySection
                membersSection
                notificationsSection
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
                ImportHistoryView(model: environment.data.members.importer(for: user.id, artwork: environment.images))
            }
            .fullScreenCover(item: $recap) { recap in
                RecapView(model: recap)
            }
            .task { await profile.load() }
            .sensoryFeedback(.success, trigger: account.addedPasskey) { _, added in added }
        }
    }

    /// The profile's own rows, already read, so Year in Review opens from here at once too.
    private var profile: ProfileModel {
        environment.data.members.profile(for: user.id)
    }

    /// A passkey for this device, made by iOS's own sheet and kept in iCloud Keychain, like the passkey row in an Apple Account.
    private var passkeySection: some View {
        Section {
            Button {
                Task { await account.addPasskey(authorize: PasskeyAuthorizer.registration(using: authorizationController)) }
            } label: {
                BusyLabel(isBusy: account.isAddingPasskey) {
                    SettingsLabel("Add a Passkey", symbol: SettingsViewConstants.Symbol.passkey, tint: .gray)
                }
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
            Toggle(isOn: appLockEnabled) {
                SettingsLabel(environment.appLock.biometry.requireTitle, symbol: environment.appLock.biometry.symbol, tint: .green)
            }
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
                    directory: environment.data.members.directory(for: user.id),
                    activity: environment.data.members.activity(for: user.id)
                )
            } label: {
                SettingsLabel("Blocked Members", symbol: SettingsViewConstants.Symbol.blocked, tint: .red)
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
            LabeledContent {
                Text(notificationStatus)
            } label: {
                SettingsLabel("Notifications", symbol: SettingsViewConstants.Symbol.notifications, tint: .red)
            }
            if environment.push.authorization == .notDetermined || environment.push.authorization == .provisional {
                Button {
                    Task { await environment.push.turnOn() }
                } label: {
                    SettingsLabel("Turn On Notifications", symbol: SettingsViewConstants.Symbol.turnOn, tint: .blue)
                }
                .accessibilityIdentifier(AccessibilityID.Settings.notifications)
            } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                Button { openURL(url) } label: {
                    SettingsLabel("Notification Settings", symbol: SettingsViewConstants.Symbol.system, tint: .gray)
                }
                    .accessibilityIdentifier(AccessibilityID.Settings.notifications)
            }
            PushChoiceToggles(weeklyDigest: environment.weeklyDigest, reactions: environment.reactionPushes, userID: user.id)
        } header: {
            SectionTitle("Notifications")
        } footer: {
            Text("The recap comes on Sunday mornings with what the people you follow watched. Reactions tell you when a friend reacts.")
                .foregroundStyle(Palette.secondaryText)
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
