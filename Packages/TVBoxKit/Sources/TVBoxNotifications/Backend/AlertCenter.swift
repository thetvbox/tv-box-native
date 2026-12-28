import Foundation

/// The notifications iOS holds for this phone to show later.
public nonisolated protocol AlertCenter: Sendable {
    /// What's waiting, by id, with a fingerprint of each to tell whether it changed.
    func waiting() async -> [String: String]
    /// Sets an alert to arrive at its time, in place of one with the same id.
    func schedule(_ alert: EpisodeAlert) async
    /// Sets it again with its show's poster, or leaves it as it was when the poster can't be had.
    func addPoster(to alert: EpisodeAlert) async
    func remove(_ ids: [String]) async
    /// Takes back every alert, waiting or already shown.
    func removeAll() async
}
