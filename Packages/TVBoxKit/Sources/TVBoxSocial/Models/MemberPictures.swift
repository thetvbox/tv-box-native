import Foundation
import Observation
import TVBoxData

/// Everyone's profile pictures by username, so a new one shows wherever its owner does; without one, people show their initials.
@MainActor
@Observable
public final class MemberPictures {
    public private(set) var isSaving = false
    public private(set) var errorMessage: String?
    private var known: [String: Picture] = [:]
    /// The signed-in member's picture once changed here, which older rows still being read can't undo.
    private var changed: [String: Picture] = [:]

    @ObservationIgnored private let backend: any PictureBackend
    @ObservationIgnored private let base: URL

    public init(backend: any PictureBackend, base: URL) {
        self.backend = backend
        self.base = base
    }

    /// Where Supabase serves the pictures of one project.
    public static func base(of project: URL) -> URL {
        project.appending(path: SocialConstants.picturesPath)
    }

    /// The address of someone's picture: the latest one known here, or else the one their row came with.
    public func url(of username: String, path: String? = nil) -> URL? {
        let picture = changed[username] ?? known[username] ?? Picture(path: path)
        return picture.path.map { base.appending(path: $0) }
    }

    /// Notes the pictures of members just read, whoever asked for them.
    public func learn(_ members: [Member]) {
        let latest = known.merging(members.map { ($0.username, Picture(path: $0.avatarPath)) }) { _, new in new }
        if latest != known { known = latest }
    }

    /// Saves a new picture and returns its address, or nil when it couldn't be saved.
    public func save(_ picture: Data, userID: UUID, username: String) async -> URL? {
        let path = await change(username) { [backend] in try await backend.save(picture, userID: userID) }
        return path == nil ? nil : url(of: username)
    }

    /// Goes back to initials; false when that couldn't be saved.
    public func remove(userID: UUID, username: String) async -> Bool {
        await change(username) { [backend] in
            try await backend.remove(userID: userID)
            return nil
        } != nil
    }

    /// Keeps the signed-in member's picture beside their new username.
    public func renamed(from old: String, to new: String) {
        guard old != new else { return }
        if let picture = known.removeValue(forKey: old) { known[new] = picture }
        if let picture = changed.removeValue(forKey: old) { changed[new] = picture }
    }

    public func dismissError() {
        errorMessage = nil
    }

    /// Forgets everyone, as signing out does.
    public func reset() {
        known = [:]
        changed = [:]
        errorMessage = nil
    }

    private func change(_ username: String, _ work: () async throws -> String?) async -> Picture? {
        guard !isSaving else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let picture = Picture(path: try await work())
            changed[username] = picture
            return picture
        } catch {
            errorMessage = DataError.message(for: error)
            return nil
        }
    }
}

/// Where someone's picture is kept, or that they have none.
private struct Picture: Equatable {
    let path: String?
}

/// Members as another backend reads them, telling `MemberPictures` about each one's picture on the way.
public nonisolated struct PicturedMembers: MembersBackend {
    private let members: any MembersBackend
    private let pictures: MemberPictures

    public init(_ members: any MembersBackend, pictures: MemberPictures) {
        self.members = members
        self.pictures = pictures
    }

    public func fetchAll() async throws -> [Member] {
        let all = try await members.fetchAll()
        await pictures.learn(all)
        return all
    }

    public func find(_ query: String) async throws -> [Member] {
        let found = try await members.find(query)
        await pictures.learn(found)
        return found
    }

    public func fetchCard(username: String) async throws -> MemberCard? {
        let card = try await members.fetchCard(username: username)
        await pictures.learn([card?.member].compactMap(\.self))
        return card
    }
}
