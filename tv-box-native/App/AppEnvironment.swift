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
    /// Proves to the server that this is the real app.
    let appCheck: any AppCheck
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
    /// New-episode alerts this phone sets for itself.
    let episodeAlerts: EpisodeAlerts
    /// Whether the Sunday recap of friends' week is on.
    let weeklyDigest: PushChoiceModel
    /// Whether a friend's reaction sends a push.
    let reactionPushes: PushChoiceModel
    let problemReports: any ProblemReportBackend
    let data: DataServices
    /// What someone looks around with before they have an account.
    let visitor: DataServices
    /// Asks them for one, and holds what they tapped until they do.
    let gate: AccountGate
    let routes = AppRoutes()
    let glance: GlanceSync
    let images: ImagePipeline
    /// Everyone's profile pictures.
    let pictures: MemberPictures
    /// True in UI tests: sign-in offers no saved passkey, and welcome backgrounds hold still so audits measure a steady screen.
    let isOffline: Bool
}

extension AppEnvironment {
    var visit: Visit {
        Visit(gate: gate, authModel: authModel, routes: routes, offersSavedPasskey: !isOffline)
    }

    /// The services this launch asks for.
    static func forLaunch(_ mode: LaunchMode = .detect()) -> AppEnvironment {
        if case .uiTest(let scenario) = mode { .offline(scenario: scenario) } else { .live() }
    }

    private static func live() -> AppEnvironment {
        let factory = SupabaseClientFactory(url: Secrets.supabaseURL, key: Secrets.supabaseAnonKey)
        let client = factory.makeClient()
        let appCheck = SupabaseAppCheck(client: client)
        let (gate, sources) = (AccountGate(), ShowSources.live())
        let splits = SupabaseSeasonSplitBackend(client: client)
        let pictures = MemberPictures(
            backend: SupabasePictureBackend(client: client), base: MemberPictures.base(of: Secrets.supabaseURL)
        )
        return AppEnvironment(
            authModel: .supabase(
                client: client, linkClient: factory.makeEphemeralClient(), appCheck: appCheck,
                history: DeviceHistory(defaults: .standard, earlierSigns: [ShellConstants.whatsNewKey])
            ),
            appCheck: appCheck,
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
            episodeAlerts: EpisodeAlerts(center: SystemAlertCenter()),
            weeklyDigest: PushChoiceModel(backend: SupabasePushChoiceBackend.weeklyDigest(client: client)),
            reactionPushes: PushChoiceModel(backend: SupabasePushChoiceBackend.reactions(client: client)),
            problemReports: SupabaseProblemReportBackend(client: client),
            data: DataServices(
                library: .supabase(client: client),
                shared: SharedBackends(
                    splits: splits,
                    overrides: SupabaseStreamingOverrideBackend(client: client),
                    members: PicturedMembers(SupabaseMembersBackend(client: client), pictures: pictures),
                    groupChanges: SupabaseGroupChangesBackend(client: client),
                    guide: CachedStreamingGuide(backend: SupabaseStreamingGuideBackend(client: client)),
                    safety: SupabaseMemberSafetyBackend(client: client),
                    reactions: SupabaseReactionsBackend(client: client),
                    privacy: SupabasePrivacyBackend(client: client),
                    popular: SupabasePopularShowsBackend(client: client)
                ),
                sources: sources,
                snapshots: .standard(),
                gate: gate
            ),
            visitor: .visitor(
                // A guide of its own, so a member never gets the charts kept from before they signed in.
                splits: splits, guide: CachedStreamingGuide(backend: SupabaseStreamingGuideBackend(client: client)), sources: sources,
                gate: gate
            ),
            gate: gate,
            glance: GlanceSync(publisher: .live),
            images: ImagePipeline(),
            pictures: pictures,
            isOffline: false
        )
    }
}
