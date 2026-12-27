/// The two sides of Activity: what the people someone follows are up to, and what TV Box as a whole is watching.
public nonisolated enum ActivityScope: String, CaseIterable, Identifiable, Sendable {
    case following
    case trending

    public var id: Self { self }
}
