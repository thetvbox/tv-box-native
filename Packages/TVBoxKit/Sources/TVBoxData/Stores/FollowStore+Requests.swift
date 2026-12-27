import Foundation

/// Asking to follow, and answering those who ask.
extension FollowStore {
    /// Takes back a request that hasn't been answered.
    @discardableResult
    public func takeBackRequest(to memberID: UUID) async -> Bool {
        guard !pendingFollows.contains(memberID), asked.remove(memberID) != nil else { return true }
        pendingUnfollows.insert(memberID)
        defer { pendingUnfollows.remove(memberID) }
        return await save(memberID) { try await backend.takeBackRequest(to: memberID) } putBack: { asked.insert(memberID) }
    }

    /// Lets someone in or turns them down, taking them off the list at once.
    @discardableResult
    public func answerRequest(from member: Member, accept: Bool, at date: Date) async -> Bool {
        guard let index = requests.firstIndex(where: { $0.id == member.id }) else { return true }
        requests.remove(at: index)
        let saved = await save(member.id) { try await backend.answerRequest(from: member.id, accept: accept) } putBack: {
            requests.insert(member, at: min(index, requests.count))
        }
        if saved, accept, !followsYou(member.id) {
            followers.insert(Follow.draft(follower: member.id, followed: userID, at: date), at: 0)
        }
        return saved
    }

    /// Stops someone following the member; they aren't told.
    @discardableResult
    public func removeFollower(_ memberID: UUID) async -> Bool {
        guard let index = followers.firstIndex(where: { $0.followerID == memberID }) else { return true }
        let removed = followers.remove(at: index)
        return await save(memberID) { try await backend.removeFollower(memberID) } putBack: {
            followers.insert(removed, at: min(index, followers.count))
        }
    }

    /// Runs a change already on screen, putting it back and saying why if the server didn't take it.
    private func save(_ memberID: UUID, _ change: () async throws -> Void, putBack: () -> Void) async -> Bool {
        saveError = nil
        changes.begin(memberID)
        defer { changes.end(memberID) }
        do {
            try await change()
            return true
        } catch {
            putBack()
            saveError = DataError.message(for: error)
            return false
        }
    }
}
