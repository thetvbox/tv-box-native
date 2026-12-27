/// Where the signed-in member stands with someone: not following, waiting to be let in, or following.
public nonisolated enum FollowState: String, Decodable, Sendable {
    case none
    case requested
    case following
}
