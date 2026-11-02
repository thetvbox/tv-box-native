import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxNotifications
import TVBoxOnboarding
import TVBoxShell

/// The app's long-lived services for the launch mode: real Supabase backends, or offline stubs for UI tests.
struct AppEnvironment {
    let authModel: AuthModel
    let profileBackend: ProfileBackend
    let appLock: AppLock
    let appearance: AppearanceStore
    let notifications: NotificationsModel
    let push: PushModel
    let routes: AppRoutes

    init(mode: LaunchMode = .detect()) {
        switch mode {
        case .live:
            self = Self.live()
        case .uiTest(let scenario):
            self = Self.offline(scenario: scenario)
        }
    }

    private init(
        authModel: AuthModel,
        profileBackend: ProfileBackend,
        appLock: AppLock,
        appearance: AppearanceStore,
        notifications: NotificationsModel,
        push: PushModel
    ) {
        self.authModel = authModel
        self.profileBackend = profileBackend
        self.appLock = appLock
        self.appearance = appearance
        self.notifications = notifications
        self.push = push
        routes = AppRoutes()
    }

    private static func offline(scenario: UITestScenario) -> AppEnvironment {
        let backend = OfflineBackend(scenario: scenario)
        let defaults = UserDefaults(suiteName: ShellConstants.uiTestDefaultsSuite) ?? .standard
        defaults.removePersistentDomain(forName: ShellConstants.uiTestDefaultsSuite)
        defaults.set(scenario == .locked, forKey: ShellConstants.appLockKey)
        return AppEnvironment(
            authModel: AuthModel(backend: backend),
            profileBackend: backend,
            appLock: AppLock(authenticator: OfflineDeviceAuthenticator(confirms: scenario != .locked), defaults: defaults),
            appearance: AppearanceStore(defaults: defaults),
            notifications: NotificationsModel(backend: OfflineNotificationsBackend(userID: AppUser.sample().id), badge: SilentAppBadge()),
            push: PushModel(
                permission: OfflineNotificationPermission(),
                devices: OfflinePushDeviceBackend(),
                registrar: SilentRemoteRegistrar(),
                environment: .sandbox,
                defaults: defaults
            )
        )
    }

    private static func live() -> AppEnvironment {
        let factory = SupabaseClientFactory(url: Secrets.supabaseURL, key: Secrets.supabaseAnonKey)
        let client = factory.makeClient()
        let authModel = AuthModel(
            session: SupabaseSessionBackend(client: client),
            signIn: SupabaseSignInBackend(client: client),
            account: SupabaseAccountBackend(client: client, linkClient: factory.makeEphemeralClient())
        )
        return AppEnvironment(
            authModel: authModel,
            profileBackend: SupabaseProfileBackend(client: client),
            appLock: AppLock(authenticator: LocalDeviceAuthenticator()),
            appearance: AppearanceStore(),
            notifications: NotificationsModel(backend: SupabaseNotificationsBackend(client: client), badge: NotificationCenterBadge()),
            push: PushModel(
                permission: SystemNotificationPermission(),
                devices: SupabasePushDeviceBackend(client: client),
                registrar: SystemRemoteRegistrar(),
                environment: .forThisBuild
            )
        )
    }
}
