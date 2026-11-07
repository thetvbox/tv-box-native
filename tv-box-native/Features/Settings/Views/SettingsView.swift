import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import TVBoxShell
import UIKit

/// Settings laid out like iOS Settings: account, appearance, privacy, notifications, and about, with Sign Out at the end.
struct SettingsView: View {
    let user: AppUser
    let environment: AppEnvironment
    @State private var confirmingSignOut = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Username", value: "@\(user.username)")
                }
                appearanceSection
                privacySection
                notificationsSection
                aboutSection
                Section {
                    Button("Sign Out", role: .destructive) { confirmingSignOut = true }
                        .accessibilityIdentifier(AccessibilityID.Settings.signOut)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .accessibilityIdentifier(AccessibilityID.Settings.screen)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .confirmationDialog("Sign out of TV Box?", isPresented: $confirmingSignOut, titleVisibility: .visible) {
                Button("Sign Out", role: .destructive) {
                    Task {
                        await environment.push.signOut()
                        await environment.authModel.signOut()
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: environment.appearance.preference)
        }
    }

    private var appearanceSection: some View {
        Section {
            Picker("Appearance", selection: appearance) {
                ForEach(AppearancePreference.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .accessibilityIdentifier(AccessibilityID.Settings.appearance)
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
            Text("TV Box asks for it each time you open the app, and hides your shows in the app switcher.")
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
        } header: {
            SectionTitle("Notifications")
        }
    }

    private var aboutSection: some View {
        Section {
            NavigationLink("Privacy Policy") {
                PrivacyPolicyView()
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

    private var appearance: Binding<AppearancePreference> {
        Binding(get: { environment.appearance.preference }, set: { environment.appearance.choose($0) })
    }

    private var appLockEnabled: Binding<Bool> {
        Binding(get: { environment.appLock.isEnabled }, set: { enabled in Task { await environment.appLock.setEnabled(enabled) } })
    }
}

private extension AppearancePreference {
    var title: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

#Preview {
    SettingsView(user: AppUser.sample(), environment: AppEnvironment(mode: .uiTest(.ready)))
}
