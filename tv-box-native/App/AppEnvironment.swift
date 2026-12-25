import SwiftUI
import TVBoxAuth
import TVBoxCore
import TVBoxData
import TVBoxIntents
import TVBoxNotifications
import TVBoxOnboarding
import TVBoxShell
import TVBoxSocial

/// The app's long-lived services for the launch mode: real Supabase backends, or offline stubs for UI tests.
struct AppEnvironment {
    let authModel: AuthModel
    let profileBackend: ProfileBackend
    let appLock: AppLock
    /// Apple's age check, where the law asks apps for one.
    let ageGate: AgeGate
    let ageSignal: any AgeSignal
    let appearance: AppearanceStore
    let viewing: ViewingPreferences
    /// When to ask for an App Store rating.
    let rating: RatingPrompt
    let notifications: NotificationsModel
    let push: PushModel
    /// Whether the Sunday recap of friends' week is on.
    let weeklyDigest: PushChoiceModel
    /// Whether a friend's reaction sends a push.
    let reactionPushes: PushChoiceModel
    let problemReports: any ProblemReportBackend
    let data: DataServices
    let routes: AppRoutes
    let images: ImagePipeline
    /// Everyone's profile pictures.
    let pictures: MemberPictures
    let glance: GlanceSync
    /// True in UI tests: sign-in offers no saved passkey, and welcome backgrounds hold still so audits measure a steady screen.
    let isOffline: Bool

    init(mode: LaunchMode = .detect()) {
        self = if case .uiTest(let scenario) = mode { Self.offline(scenario: scenario) } else { Self.live() }
    }

    private init(
        authModel: AuthModel,
        profileBackend: ProfileBackend,
        appLock: AppLock,
        ageGate: AgeGate,
        ageSignal: any AgeSignal,
        appearance: AppearanceStore,
        viewing: ViewingPreferences,
        rating: RatingPrompt,
        notifications: NotificationsModel,
        push: PushModel,
        weeklyDigest: PushChoiceModel,
        reactionPushes: PushChoiceModel,
        problemReports: any ProblemReportBackend,
        data: DataServices,
        glance: GlanceSync,
        images: ImagePipeline,
        pictures: MemberPictures,
        isOffline: Bool
    ) {
        self.authModel = authModel
        self.profileBackend = profileBackend
        self.appLock = appLock
        self.ageGate = ageGate
        self.ageSignal = ageSignal
        self.appearance = appearance
        self.viewing = viewing
        self.rating = rating
        self.notifications = notifications
        self.push = push
        self.weeklyDigest = weeklyDigest
        self.reactionPushes = reactionPushes
        self.problemReports = problemReports
        self.data = data
        self.glance = glance
        self.isOffline = isOffline
        self.images = images
        self.pictures = pictures
        routes = AppRoutes()
    }

    private static func offline(scenario: UITestScenario) -> AppEnvironment {
        let faults = OfflineFaults(arguments: ProcessInfo.processInfo.arguments)
        let backend = OfflineBackend(scenario: scenario, faults: faults)
        let defaults = UserDefaults(suiteName: ShellConstants.uiTestDefaultsSuite) ?? .standard
        defaults.removePersistentDomain(forName: ShellConstants.uiTestDefaultsSuite)
        defaults.set(scenario == .locked, forKey: ShellConstants.appLockKey)
        let appearance = AppearanceStore(defaults: defaults)
        if ProcessInfo.processInfo.arguments.contains(OfflineConstants.darkAppearanceArgument) { appearance.choose(.dark) }
        let viewing = ViewingPreferences(defaults: defaults)
        if ProcessInfo.processInfo.arguments.contains(OfflineConstants.hideSpoilersArgument) { viewing.setHidesSpoilers(true) }
        if ProcessInfo.processInfo.arguments.contains(OfflineConstants.ImportFile.pasteArgument) { OfflineImportSamples.copyToPasteboard() }
        if ProcessInfo.processInfo.arguments.contains(OfflineConstants.ratingArgument) {
            defaults.set(Date.distantPast, forKey: ShellConstants.Rating.firstUseKey)
            defaults.set(ShellConstants.Rating.finishedShows - 1, forKey: ShellConstants.Rating.finishedKey)
        }
        let quietPush = ProcessInfo.processInfo.arguments.contains(OfflineConstants.quietPushArgument)
        let pictures = MemberPictures(backend: OfflinePictureBackend(faults: faults), base: OfflinePictures.base)
        let hasPasscode = !ProcessInfo.processInfo.arguments.contains(OfflineConstants.noPasscodeArgument)
        return AppEnvironment(
            authModel: AuthModel(backend: backend),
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
                backend: OfflineNotificationsBackend(userID: AppUser.sample().id, faults: faults),
                badge: SilentAppBadge()
            ),
            push: PushModel(
                permission: OfflineNotificationPermission(answer: quietPush ? .provisional : .notDetermined),
                devices: OfflinePushDeviceBackend(),
                registrar: SilentRemoteRegistrar(),
                environment: .sandbox,
                defaults: defaults
            ),
            weeklyDigest: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            reactionPushes: PushChoiceModel(backend: OfflinePushChoiceBackend()),
            problemReports: OfflineProblemReportBackend(faults: faults),
            data: .offline(scenario: scenario, preferences: defaults, faults: faults, pictures: pictures),
            glance: GlanceSync(publisher: UpNextPublisher(fetchPoster: { _ in nil }, reloadWidgets: {})),
            images: ImagePipeline(
                loader: OfflineConstants.usesLiveCatalog ? TourArtworkLoader(tmdb: DataServices.tourCatalog) : OfflineArtworkLoader()
            ),
            pictures: pictures,
            isOffline: true
        )
    }

    private static func live() -> AppEnvironment {
        let factory = SupabaseClientFactory(url: Secrets.supabaseURL, key: Secrets.supabaseAnonKey)
        let client = factory.makeClient()
        let authModel = AuthModel(
            session: SupabaseSessionBackend(client: client),
            signIn: SupabaseSignInBackend(client: client),
            account: SupabaseAccountBackend(client: client, linkClient: factory.makeEphemeralClient()),
            settings: SupabaseAccountSettingsBackend(client: client)
        )
        let pictures = MemberPictures(
            backend: SupabasePictureBackend(client: client), base: MemberPictures.base(of: Secrets.supabaseURL)
        )
        return AppEnvironment(
            authModel: authModel,
            profileBackend: SupabaseProfileBackend(client: client),
            appLock: AppLock(authenticator: LocalDeviceAuthenticator()),
            ageGate: AgeGate(),
            ageSignal: AppleAgeSignal(),
            appearance: AppearanceStore(),
            viewing: ViewingPreferences(),
            rating: RatingPrompt(version: WhatsNewNotes.version),
            notifications: NotificationsModel(backend: SupabaseNotificationsBackend(client: client), badge: NotificationCenterBadge()),
            push: PushModel(
                permission: SystemNotificationPermission(),
                devices: SupabasePushDeviceBackend(client: client),
                registrar: SystemRemoteRegistrar(),
                environment: .forThisBuild
            ),
            weeklyDigest: PushChoiceModel(backend: SupabasePushChoiceBackend.weeklyDigest(client: client)),
            reactionPushes: PushChoiceModel(backend: SupabasePushChoiceBackend.reactions(client: client)),
            problemReports: SupabaseProblemReportBackend(client: client),
            data: .live(
                library: .supabase(client: client),
                shared: SharedBackends(
                    splits: SupabaseSeasonSplitBackend(client: client),
                    overrides: SupabaseStreamingOverrideBackend(client: client),
                    showRatings: SupabaseShowRowBackend<ShowRating>(client: client),
                    seasonRatings: SupabaseSeasonRatingBackend(client: client),
                    members: PicturedMembers(SupabaseMembersBackend(client: client), pictures: pictures),
                    groupChanges: SupabaseGroupChangesBackend(client: client),
                    guide: CachedStreamingGuide(backend: SupabaseStreamingGuideBackend(client: client)),
                    safety: SupabaseMemberSafetyBackend(client: client),
                    reactions: SupabaseReactionsBackend(client: client)
                )
            ),
            glance: GlanceSync(publisher: .live),
            images: ImagePipeline(),
            pictures: pictures,
            isOffline: false
        )
    }
}
