import Foundation

/// Reactions on friends' activity, one per member per thing someone did.
public protocol ReactionsBackend: Sendable {
    /// The group's reactions, newest first, up to a limit.
    func fetchAll(limit: Int) async throws -> [ActivityReaction]
    /// Leaves a reaction, replacing the member's earlier one on the same thing.
    func react(_ reaction: ActivityReaction) async throws
    /// Takes back the member's reaction on one thing.
    func removeReaction(on target: ReactionTarget, userID: UUID) async throws
}
