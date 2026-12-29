import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxNotifications
import UIKit

/// Whether TV Box may notify you at all, then each kind of news it sends and when.
struct NotificationSettingsView: View {
    let user: AppUser
    let environment: AppEnvironment
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                permission
            } footer: {
                if environment.push.authorization == .denied {
                    Text("Notifications are off for TV Box in the Settings app.")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            Section {
                EpisodeAlertSettings(alerts: environment.episodeAlerts)
            } footer: {
                Text("New episodes of your shows come together, once a day at most.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                PushChoiceToggles(weeklyDigest: environment.weeklyDigest, reactions: environment.reactionPushes, userID: user.id)
            } header: {
                SectionTitle("Friends")
            } footer: {
                Text("The recap comes on Sunday mornings with what your friends watched. Reactions tell you when a friend reacts.")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .navigationTitle("Notifications")
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
    }

    /// iOS's own question while it can still be asked, and its settings after that.
    @ViewBuilder private var permission: some View {
        if environment.push.authorization == .notDetermined || environment.push.authorization == .provisional {
            Button {
                Task { await environment.push.turnOn() }
            } label: {
                SettingsLabel("Turn On Notifications", symbol: SettingsViewConstants.Symbol.turnOn, tint: .blue)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.notifications)
        } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            Button { openURL(url) } label: {
                SettingsLabel("Sounds, Badges, and Banners", symbol: SettingsViewConstants.Symbol.system, tint: .gray)
            }
            .accessibilityIdentifier(AccessibilityID.Settings.notifications)
        }
    }
}

extension PushAuthorization {
    /// How Settings says it beside Notifications.
    var status: LocalizedStringKey {
        switch self {
        case .authorized: "On"
        case .provisional: "Quiet"
        case .denied, .notDetermined: "Off"
        }
    }
}

#Preview {
    NavigationStack {
        NotificationSettingsView(user: PreviewSamples.user, environment: PreviewSamples.environment(.ready))
    }
}
