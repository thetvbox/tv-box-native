import Foundation
import Observation
import os

/// Push notifications for the signed-in member: quiet delivery from the start, the banner prompt, and this phone's APNs token.
@MainActor
@Observable
public final class PushModel {
    public private(set) var authorization: PushAuthorization = .notDetermined
    private(set) var isPromptDismissed: Bool

    @ObservationIgnored private let permission: any NotificationPermission
    @ObservationIgnored private let devices: any PushDeviceBackend
    @ObservationIgnored private let registrar: any RemoteNotificationRegistrar
    @ObservationIgnored private let environment: PushEnvironment
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var deviceToken: String?
    @ObservationIgnored private var signedIn = false
    @ObservationIgnored private let logger = Logger(subsystem: NotificationsLog.subsystem, category: NotificationsLog.pushCategory)

    public init(
        permission: any NotificationPermission,
        devices: any PushDeviceBackend,
        registrar: any RemoteNotificationRegistrar,
        environment: PushEnvironment,
        defaults: UserDefaults = .standard
    ) {
        self.permission = permission
        self.devices = devices
        self.registrar = registrar
        self.environment = environment
        self.defaults = defaults
        isPromptDismissed = defaults.bool(forKey: NotificationsConstants.promptDismissedKey)
    }

    /// True while Home should invite the member to turn on banners.
    public var showsPrompt: Bool {
        !isPromptDismissed && (authorization == .notDetermined || authorization == .provisional)
    }

    /// On sign-in: starts quiet delivery without a prompt, then asks iOS for this phone's token.
    public func accountReady() async {
        signedIn = true
        authorization = await permission.status()
        if authorization == .notDetermined {
            authorization = await permission.requestQuietDelivery()
        }
        registerIfAllowed()
    }

    /// Re-reads the setting when the app comes back, since the member may have changed it in iOS Settings.
    public func refresh() async {
        authorization = await permission.status()
        if signedIn { registerIfAllowed() }
    }

    /// Asks for banners and sounds, from the card on Home or from Settings.
    public func turnOn() async {
        authorization = await permission.requestAlerts()
        dismissPrompt()
        registerIfAllowed()
    }

    /// Hides the card on Home for good.
    public func dismissPrompt() {
        isPromptDismissed = true
        defaults.set(true, forKey: NotificationsConstants.promptDismissedKey)
    }

    /// Saves the token APNs gave this phone for the signed-in member.
    public func received(deviceToken data: Data) async {
        let token = data.map { String(format: NotificationsConstants.hexByteFormat, $0) }.joined()
        deviceToken = token
        guard signedIn else { return }
        do {
            try await devices.register(token: token, environment: environment)
        } catch {
            logger.error("Saving the push token failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Before signing out: stops pushes to this phone for the member who is leaving.
    public func signOut() async {
        guard signedIn else { return }
        signedIn = false
        guard let deviceToken else { return }
        do {
            try await devices.unregister(token: deviceToken)
        } catch {
            logger.error("Removing the push token failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// When the session ends some other way, stops saving tokens for it.
    public func accountEnded() {
        signedIn = false
    }

    private func registerIfAllowed() {
        guard authorization.allowsDelivery else { return }
        registrar.register()
    }
}
