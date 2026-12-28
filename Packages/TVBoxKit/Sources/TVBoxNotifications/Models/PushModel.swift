import Foundation
import Observation
import os
import TVBoxCore

/// Push notifications for the signed-in member: the system permission prompt once there's something to hear about, and this phone's token.
@MainActor
@Observable
public final class PushModel {
    public private(set) var authorization: PushAuthorization = .notDetermined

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
    }

    /// On sign-in: registers this phone if notifications are already allowed, and leaves asking until there's something to be told.
    public func accountReady() async {
        signedIn = true
        authorization = await permission.status()
        registerIfAllowed()
    }

    /// Once there's a show or a person to hear about: shows iOS's own prompt the first time, and once to anyone still on quiet delivery.
    public func hasNewsToSend() async {
        guard signedIn else { return }
        authorization = await permission.status()
        let askedBefore = defaults.bool(forKey: NotificationsConstants.alertsRequestedKey)
        if authorization == .notDetermined || (authorization == .provisional && !askedBefore) {
            await requestAlerts()
        }
        registerIfAllowed()
    }

    /// For someone with no show yet: lets this phone's own alert arrive quietly in Notification Center, with no prompt and no token saved.
    public func allowQuietly() async {
        guard signedIn else { return }
        authorization = await permission.status()
        guard authorization == .notDetermined else { return }
        defaults.set(true, forKey: NotificationsConstants.quietForAlertsKey)
        authorization = await permission.requestQuietDelivery()
    }

    /// Re-reads the setting when the app comes back, since the member may have changed it in iOS Settings.
    public func refresh() async {
        authorization = await permission.status()
        if signedIn { registerIfAllowed() }
    }

    /// Shows iOS's notification prompt from Settings, for anyone who hasn't answered it yet.
    public func turnOn() async {
        await requestAlerts()
        registerIfAllowed()
    }

    private func requestAlerts() async {
        authorization = await permission.requestAlerts()
        defaults.set(true, forKey: NotificationsConstants.alertsRequestedKey)
        defaults.removeObject(forKey: NotificationsConstants.quietForAlertsKey)
    }

    /// Saves the token APNs gave this phone for the signed-in member.
    public func received(deviceToken data: Data) async {
        let token = data.hexString
        deviceToken = token
        guard signedIn else { return }
        do {
            try await devices.register(token: token, environment: environment)
        } catch {
            logger.error("Saving the push token failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Before signing out: stops pushes to this phone for the member who is leaving, giving up after a few seconds offline.
    public func signOut() async {
        guard signedIn else { return }
        signedIn = false
        guard let deviceToken else { return }
        let devices = devices
        do {
            try await Deadline.run(within: Deadline.signOut) { try await devices.unregister(token: deviceToken) }
        } catch {
            logger.error("Removing the push token failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// When the session ends some other way, stops saving tokens for it.
    public func accountEnded() {
        signedIn = false
    }

    private func registerIfAllowed() {
        let onlyAlerts = authorization == .provisional && defaults.bool(forKey: NotificationsConstants.quietForAlertsKey)
        guard authorization.allowsDelivery, !onlyAlerts else { return }
        registrar.register()
    }
}
