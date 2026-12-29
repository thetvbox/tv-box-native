import Foundation
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxIntents
import TVBoxNotifications
import TVBoxShell
import TVBoxSocial

/// The app's services with offline stubs, for UI tests and the App Store's screenshots.
extension AppEnvironment {
    static func offline(scenario: UITestScenario) -> AppEnvironment {
        let faults = OfflineFaults(arguments: ProcessInfo.processInfo.arguments)
        let backend = OfflineBackend(scenario: scenario, faults: faults)
        let defaults = UserDefaults(suiteName: ShellConstants.uiTestDefaultsSuite) ?? .standard
        defaults.removePersistentDomain(forName: ShellConstants.uiTestDefaultsSuite)
        defaults.set(scenario == .locked, forKey: ShellConstants.appLockKey)
        let appearance = AppearanceStore(defaults: defaults)
        if ProcessInfo.processInfo.arguments.contains(UITestArgument.darkAppearance) { appearance.choose(.dark) }
        let viewing = ViewingPreferences(defaults: defaults)
        if ProcessInfo.processInfo.arguments.contains(UITestArgument.hideSpoilers) { viewing.setHidesSpoilers(true) }
        OfflineInvitation.setPasteboard(isInvited: ProcessInfo.processInfo.arguments.contains(UITestArgument.invited))
        if ProcessInfo.processInfo.arguments.contains(UITestArgument.importPaste) { OfflineImportSamples.copyToPasteboard() }
        if ProcessInfo.processInfo.arguments.contains(UITestArgument.rating) {
            defaults.set(Date.distantPast, forKey: ShellConstants.Rating.firstUseKey)
        }
        let quietPush = ProcessInfo.processInfo.arguments.contains(UITestArgument.quietPush)
        let pictures = MemberPictures(backend: OfflinePictureBackend(faults: faults), base: OfflinePictures.base)
        let gate = AccountGate()
        let launch = OfflineLaunch(preferences: defaults, faults: faults, pictures: pictures, gate: gate)
        let hasPasscode = !ProcessInfo.processInfo.arguments.contains(UITestArgument.noPasscode)
        return AppEnvironment(
            authModel: AuthModel(backend: backend, history: scenario == .browsing ? DeviceHistory(defaults: defaults) : nil),
            appCheck: NoAppCheck(),
            profileBackend: backend,
            appLock: AppLock(
                authenticator: OfflineDeviceAuthenticator(canAuthenticate: hasPasscode, confirms: scenario != .locked),
                defaults: defaults
            ),
            ageGate: AgeGate(defaults: defaults),
            ageSignal: OfflineAgeSignal(faults: faults),
            appearance: appearance,
            viewing: viewing,
            rating: RatingPrompt(version: WhatsNewNotes.version, defaults: defaults),
            notifications: NotificationsModel(
                backend: OfflineNotificationsBackend(
                    userID: AppUser.sample().id,
                    withRequests: ProcessInfo.processInfo.arguments.contains(UITestArgument.requests), faults: faults
                ),
                badge: SilentAppBadge()
            ),
            push: PushModel(
                permission: OfflineNotificationPermission(answer: quietPush ? .provisional : .notDetermined),
                devices: OfflinePushDeviceBackend(),
                registrar: SilentRemoteRegistrar(),
                environment: .sandbox,
                defaults: defaults
            ),
            episodeAlerts: EpisodeAlerts(center: OfflineAlertCenter(), defaults: defaults),
            weeklyDigest: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            reactionPushes: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            problemReports: OfflineProblemReportBackend(faults: faults),
            data: .offline(scenario: scenario, launch: launch),
            visitor: .offlineVisitor(launch: launch),
            gate: gate,
            glance: GlanceSync(publisher: UpNextPublisher(fetchPoster: { _ in nil }, reloadWidgets: {})),
            images: ImagePipeline(
                loader: OfflineConstants.usesLiveCatalog ? TourArtworkLoader(tmdb: DataServices.tourCatalog) : OfflineArtworkLoader()
            ),
            pictures: pictures,
            isOffline: true
        )
    }
}
