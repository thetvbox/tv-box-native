import Foundation
import Observation
import TVBoxData

/// How many people left one reaction on an entry, and whether the member is one of them.
public nonisolated struct ReactionTally: Identifiable, Equatable, Sendable {
    public let emoji: ReactionEmoji
    public let count: Int
    public let includesMe: Bool

    public var id: ReactionEmoji { emoji }
}

/// The group's reactions on the feed: tallies under each entry, and the member's own, changed at once and put back if saving fails.
@MainActor
@Observable
public final class ReactionsModel {
    public private(set) var errorMessage: String?
    private var reactions: [ActivityReaction] = []
    private let backend: any ReactionsBackend
    private let userID: UUID

    public init(services: ActivityServices, userID: UUID) {
        backend = services.reactions
        self.userID = userID
    }

    /// Reads everyone's reactions; a failed read keeps what was shown.
    public func load() async {
        if let read = try? await backend.fetchAll(limit: ActivityConstants.reactionLimit) { reactions = read }
    }

    /// Each reaction left on the entry, in the menu's order.
    public func tallies(for item: ActivityFeedItem) -> [ReactionTally] {
        let target = item.reactionTarget
        let here = reactions.filter { $0.target == target }
        return ReactionEmoji.allCases.compactMap { emoji in
            let matching = here.filter { $0.emoji == emoji }
            guard !matching.isEmpty else { return nil }
            return ReactionTally(emoji: emoji, count: matching.count, includesMe: matching.contains { $0.userID == userID })
        }
    }

    /// The member's reaction on the entry, if any.
    public func mine(on item: ActivityFeedItem) -> ReactionEmoji? {
        let target = item.reactionTarget
        return reactions.first { $0.target == target && $0.userID == userID }?.emoji
    }

    /// Whether the member can react to the entry: anyone's but their own.
    public func canReact(to item: ActivityFeedItem) -> Bool {
        item.reactionTarget.userID != userID
    }

    /// Leaves the reaction, or takes it back when it's the one already there.
    public func toggle(_ emoji: ReactionEmoji, on item: ActivityFeedItem) async {
        guard canReact(to: item) else { return }
        let target = item.reactionTarget
        let previous = reactions
        let removing = mine(on: item) == emoji
        reactions.removeAll { $0.target == target && $0.userID == userID }
        if !removing { reactions.insert(ActivityReaction(target: target, userID: userID, emoji: emoji), at: 0) }
        errorMessage = nil
        do {
            if removing {
                try await backend.removeReaction(on: target, userID: userID)
            } else {
                try await backend.react(ActivityReaction(target: target, userID: userID, emoji: emoji))
            }
        } catch {
            reactions = previous
            errorMessage = DataError.message(for: error)
        }
    }

    public func dismissError() {
        errorMessage = nil
    }
}
