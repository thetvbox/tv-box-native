import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxShell

/// The Profile tab: the appearance setting and signing out; stats and lists arrive in Phase 5.
struct ProfileView: View {
    let user: AppUser
    let authModel: AuthModel
    let appearance: AppearanceStore

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Username", value: "@\(user.username)")
                }
                Section("Appearance") {
                    Picker("Appearance", selection: preference) {
                        ForEach(AppearancePreference.allCases) { choice in
                            Text(choice.title).tag(choice)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    .accessibilityIdentifier(AccessibilityID.Profile.appearance)
                }
                Section {
                    Button("Sign Out", role: .destructive) {
                        Task { await authModel.signOut() }
                    }
                    .accessibilityIdentifier(AccessibilityID.Profile.signOut)
                }
            }
            .navigationTitle(user.nameForDisplay)
            .accessibilityIdentifier(AccessibilityID.Profile.screen)
        }
    }

    private var preference: Binding<AppearancePreference> {
        Binding(get: { appearance.preference }, set: { appearance.choose($0) })
    }
}

private extension AppearancePreference {
    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

#Preview {
    ProfileView(user: AppUser.sample(), authModel: AuthModel(), appearance: AppearanceStore())
}
