import Foundation
import Observation
import TVBoxData

/// Someone's followers, or the people they follow: the member's own as they are now, and anyone else's as the server lists them.
@MainActor
@Observable
public final class FollowListModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?
    /// Who was listed when the page opened, so unfollowing someone here leaves their row to follow them again.
    private var listed: [Member] = []

    @ObservationIgnored private let memberID: UUID
    @ObservationIgnored private let showsFollowers: Bool
    @ObservationIgnored private let isMine: Bool
    @ObservationIgnored private let directory: MembersModel
    @ObservationIgnored private let backend: any FollowsBackend

    public init(of memberID: UUID, followers: Bool, isMine: Bool, directory: MembersModel, backend: any FollowsBackend) {
        self.memberID = memberID
        showsFollowers = followers
        self.isMine = isMine
        self.directory = directory
        self.backend = backend
    }

    /// Everyone on the list; the member's own followers are always as they are now, so removing one takes their row away.
    public var people: [Member] {
        guard isMine else { return listed }
        guard !showsFollowers else { return directory.followers }
        return directory.following.filter { member in !listed.contains { $0.id == member.id } } + listed
    }

    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        await refresh()
    }

    public func refresh() async {
        errorMessage = nil
        await directory.load()
        guard directory.phase == .loaded else {
            errorMessage = directory.loadError
            phase.fail()
            return
        }
        guard !isMine else {
            listed = directory.following
            phase = .loaded
            return
        }
        do {
            listed = try await backend.fetchList(of: memberID, followers: showsFollowers)
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            if phase == .loading { phase = .idle }
        } catch {
            errorMessage = DataError.message(for: error)
            phase.fail()
        }
    }
}
