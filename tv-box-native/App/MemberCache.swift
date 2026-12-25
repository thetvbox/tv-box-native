import Foundation
import TVBoxActivity
import TVBoxData
import TVBoxHome
import TVBoxImport
import TVBoxIntents
import TVBoxProfile
import TVBoxSearch
import TVBoxSocial

/// Keeps the signed-in member's library and screens alive across the app lock, and starts fresh ones when someone else signs in.
@MainActor
final class MemberCache {
    /// Whose library to read ahead at the next launch, while signing in is still being checked.
    private static let lastMemberKey = "last-member"

    private let backends: LibraryBackends
    private let services: MemberServices
    private let preferences: UserDefaults
    /// Each member's library as last read, so a launch draws Home and profiles at once while they read the server again.
    private let snapshots: LibrarySnapshotStore
    private var currentLibrary: UserLibrary?
    private var keptSnapshot: LibrarySnapshot?
    private var currentHome: HomeModel?
    private var currentProfile: ProfileModel?
    private var currentDirectory: MembersModel?
    private var currentActivity: ActivityModel?
    private var currentReactions: ReactionsModel?
    private var currentBlocks: BlockList?
    /// Other members' profiles opened this session, so a page pushed from one shares what the profile already read.
    private var publicProfiles: [UUID: ProfileModel] = [:]

    init(backends: LibraryBackends, services: MemberServices, preferences: UserDefaults, snapshots: LibrarySnapshotStore) {
        self.backends = backends
        self.services = services
        self.preferences = preferences
        self.snapshots = snapshots
        guard let last = preferences.string(forKey: Self.lastMemberKey).flatMap(UUID.init(uuidString:)) else { return }
        Task(priority: .userInitiated) { await snapshots.readAhead(userID: last) }
    }

    /// Keeps the signed-in member's library and every profile opened this session for the next launch, off the main thread.
    func keepSnapshots() {
        let mine = currentLibrary.map { [($0.userID, currentProfile?.snapshot ?? $0.snapshot)] } ?? []
        let others = publicProfiles.filter { $0.value.phase == .loaded }.map { ($0.key, $0.value.snapshot) }
        let snapshots = snapshots
        Task.detached(priority: .utility) {
            for (memberID, snapshot) in mine + others { snapshots.write(snapshot, userID: memberID) }
        }
    }

    /// Forgets every kept library, as signing out does.
    func forgetSnapshots() {
        preferences.removeObject(forKey: Self.lastMemberKey)
        snapshots.removeAll()
    }

    func library(for userID: UUID) -> UserLibrary {
        if let currentLibrary, currentLibrary.userID == userID { return currentLibrary }
        let library = UserLibrary(userID: userID, backends: backends)
        preferences.set(userID.uuidString, forKey: Self.lastMemberKey)
        keptSnapshot = snapshots.read(userID: userID)
        if let keptSnapshot { library.restore(keptSnapshot) }
        currentLibrary = library
        currentHome = nil
        currentProfile = nil
        currentDirectory = nil
        currentActivity = nil
        currentReactions = nil
        currentBlocks = nil
        publicProfiles = [:]
        return library
    }

    func home(for userID: UUID) -> HomeModel {
        let library = library(for: userID)
        if let currentHome { return currentHome }
        let home = HomeModel(library: library, services: services.home)
        currentHome = home
        return home
    }

    func profile(for userID: UUID) -> ProfileModel {
        let library = library(for: userID)
        if let currentProfile { return currentProfile }
        let profile = ProfileModel(library: library, services: services.profile)
        if let keptSnapshot { profile.restore(keptSnapshot) }
        currentProfile = profile
        return profile
    }

    /// Everyone in the group, with the member's follows.
    func directory(for userID: UUID) -> MembersModel {
        let library = library(for: userID)
        if let currentDirectory { return currentDirectory }
        let directory = MembersModel(backend: services.members, follows: library.follows, userID: userID)
        currentDirectory = directory
        return directory
    }

    /// Who the member has blocked, shared by every profile and Settings.
    func blocks(for userID: UUID) -> BlockList {
        _ = library(for: userID)
        if let currentBlocks { return currentBlocks }
        let blocks = BlockList(backend: services.safety, userID: userID)
        currentBlocks = blocks
        return blocks
    }

    /// The group feed, sharing the member's follows with Members and Profile.
    func activity(for userID: UUID) -> ActivityModel {
        let library = library(for: userID)
        if let currentActivity { return currentActivity }
        let activity = ActivityModel(
            services: services.activity,
            follows: library.follows,
            seen: ActivitySeenStore(defaults: preferences, userID: userID),
            userID: userID
        )
        currentActivity = activity
        return activity
    }

    /// Reactions on the group feed, kept with it.
    func reactions(for userID: UUID) -> ReactionsModel {
        _ = library(for: userID)
        if let currentReactions { return currentReactions }
        let reactions = ReactionsModel(services: services.activity, userID: userID)
        currentReactions = reactions
        return reactions
    }

    /// Another member's profile, kept for the session so its pages share it; the profile reads it fresh each time it opens.
    func publicProfile(of memberID: UUID) -> ProfileModel {
        if let profile = publicProfiles[memberID] { return profile }
        let snapshots = snapshots
        let library = UserLibrary(userID: memberID, backends: backends)
        let profile = ProfileModel(library: library, services: services.profile) { await snapshots.readAside(userID: memberID) }
        publicProfiles[memberID] = profile
        return profile
    }

    // periphery:ignore - TMDB for Visual Intelligence's searches, which build only for devices the scan doesn't see
    var tmdb: any TmdbService { services.tmdb }

    /// Bringing in history from another tracker; once it's saved, Profile and Home read the member's library again.
    func importer(for userID: UUID, artwork: ImagePipeline) -> ImportModel {
        let profile = profile(for: userID)
        let home = home(for: userID)
        let library = ImportLibrary(watched: backends.watched) { show in
            _ = try await home.addToWatchlist(ShowEntity(id: show.id, name: show.name, posterPath: show.posterPath))
        } refresh: {
            await profile.refresh()
            await home.refresh()
        }
        return ImportModel(userID: userID, tmdb: services.tmdb, library: library, reading: reading(artwork: artwork))
    }

    /// Search's camera, which names the show in a picture the way Import does.
    func camera(artwork: ImagePipeline) -> ShowCameraModel {
        ShowCameraModel(spotter: ShowSpotter(tmdb: services.tmdb, reading: reading(artwork: artwork)))
    }

    /// How pictures are read: Vision, and Apple Intelligence where the device has it.
    private func reading(artwork: ImagePipeline) -> ImportReading {
        ImportReading(
            vision: AppDocumentVision(artwork: artwork),
            interpreter: services.readsWithIntelligence ? ImportIntelligence.interpreter : nil
        )
    }

    /// One member's history with one show, as the viewer sees it.
    func showDiary(of memberID: UUID, showID: Int, viewer userID: UUID) -> ShowDiaryModel {
        ShowDiaryModel(memberID: memberID, showID: showID, viewerID: userID, backends: ShowDiaryBackends(library: backends))
    }

    /// The signed-in member side by side with another.
    func comparison(of userID: UUID, with memberID: UUID) -> CompareModel {
        CompareModel(myID: userID, theirID: memberID, ratings: backends.ratings, catalog: services.catalog)
    }

    /// A member's list, which the signed-in member can change when it is theirs.
    func listDetail(_ route: ListRoute, viewer userID: UUID) -> ListDetailModel {
        ListDetailModel(
            listID: route.id, ownerID: route.owner.id, viewerID: userID, backend: backends.lists, viewerLists: library(for: userID).lists
        )
    }
}
