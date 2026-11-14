/// Whose activity the feed shows: the people the member follows, or the whole group.
public nonisolated enum ActivityScope: String, CaseIterable, Identifiable, Sendable {
    case following
    case everyone

    public var id: Self { self }
}
