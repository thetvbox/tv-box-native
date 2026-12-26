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
    private var byTarget: [ReactionTarget: [ActivityReaction]] = [:]
    /// Counts reactions changed here, so a read that overlapped one doesn't undo it.
    @ObservationIgnored private var changes = 0
    private let backend: any ReactionsBackend
    private let userID: UUID

    public init(services: ActivityServices, userID: UUID) {
        backend = services.reactions
        self.userID = userID
    }

    /// Reads everyone's reactions; a failed read keeps what was shown.
    public func load() async {
        let before = changes
        guard let read = try? await backend.fetchAll(limit: ActivityConstants.reactionLimit), changes == before else { return }
        byTarget = Dictionary(grouping: read, by: \.target)
    }

    /// Each reaction left on the entry, in the menu's order.
    public func tallies(for item: ActivityFeedItem) -> [ReactionTally] {
        let here = byTarget[item.reactionTarget] ?? []
        return ReactionEmoji.allCases.compactMap { emoji in
            let matching = here.filter { $0.emoji == emoji }
            guard !matching.isEmpty else { return nil }
            return ReactionTally(emoji: emoji, count: matching.count, includesMe: matching.contains { $0.userID == userID })
        }
    }

    /// The member's reaction on the entry, if any.
    public func mine(on item: ActivityFeedItem) -> ReactionEmoji? {
        byTarget[item.reactionTarget]?.first { $0.userID == userID }?.emoji
    }

    /// Whether the member can react to the entry: anyone's but their own.
    public func canReact(to item: ActivityFeedItem) -> Bool {
        item.reactionTarget.userID != userID
    }

    /// Leaves the reaction, or takes it back when it's the one already there.
    public func toggle(_ emoji: ReactionEmoji, on item: ActivityFeedItem) async {
        guard canReact(to: item) else { return }
        let target = item.reactionTarget
        let previous = mine(on: item)
        let removing = previous == emoji
        put(removing ? nil : emoji, on: target)
        errorMessage = nil
        do {
            if removing {
                try await backend.removeReaction(on: target, userID: userID)
            } else {
                try await backend.react(ActivityReaction(target: target, userID: userID, emoji: emoji))
            }
        } catch {
            put(previous, on: target)
            errorMessage = DataError.message(for: error)
        }
    }

    /// Sets the member's one reaction on an entry, or takes it off.
    private func put(_ emoji: ReactionEmoji?, on target: ReactionTarget) {
        changes += 1
        let others = byTarget[target, default: []].filter { $0.userID != userID }
        byTarget[target] = emoji.map { [ActivityReaction(target: target, userID: userID, emoji: $0)] + others } ?? others
    }

    public func dismissError() {
        errorMessage = nil
    }
}
