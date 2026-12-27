import Foundation
import Observation
import TVBoxData

/// Whoever a profile page is about, found by their username: someone the member knows, or what anyone may see of a stranger.
@MainActor
@Observable
public final class MemberCardModel {
    public private(set) var member: Member?
    /// How many follow them and are followed, for someone whose own rows are closed.
    public private(set) var card: MemberCard?
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    @ObservationIgnored private let username: String
    @ObservationIgnored private let directory: MembersModel
    @ObservationIgnored private let backend: any MembersBackend

    public init(username: String, directory: MembersModel, backend: any MembersBackend) {
        self.username = username
        self.directory = directory
        self.backend = backend
        member = directory.members.first { $0.username == username }
        if let member, directory.canSee(member) { phase = .loaded }
    }

    /// Whether their shows are the member's to see, which changes the moment they're followed, let in, or unfollowed.
    public var canSee: Bool {
        member.map(directory.canSee) ?? false
    }

    /// True once nobody has that name, or they and the member are kept apart by a block.
    public var isMissing: Bool {
        phase == .loaded && member == nil
    }

    /// Finds them among the people known here, and asks the server only for someone whose shows are closed to the member.
    public func load() async {
        if phase != .loaded { phase = .loading }
        errorMessage = nil
        await directory.load()
        guard directory.phase == .loaded else {
            errorMessage = directory.loadError
            phase.fail()
            return
        }
        if let known = directory.members.first(where: { $0.username == username }), directory.canSee(known) {
            member = known
            phase = .loaded
            return
        }
        do {
            card = try await backend.fetchCard(username: username)
            member = card?.member
            if let member { directory.remember(member) }
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            if phase == .loading { phase = .idle }
        } catch {
            errorMessage = DataError.message(for: error)
            phase.fail()
        }
    }
}
