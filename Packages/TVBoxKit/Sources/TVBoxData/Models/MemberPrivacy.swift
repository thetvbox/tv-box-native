/// Who can see what a member watches, and whether searching finds them.
public nonisolated struct MemberPrivacy: Codable, Equatable, Sendable {
    /// Anyone can follow them and see their shows, in place of only the people they approve.
    public var isOpen: Bool
    public var isFindable: Bool

    enum CodingKeys: String, CodingKey {
        case isOpen = "is_open"
        case isFindable = "is_findable"
    }

    public init(isOpen: Bool = false, isFindable: Bool = true) {
        self.isOpen = isOpen
        self.isFindable = isFindable
    }
}
