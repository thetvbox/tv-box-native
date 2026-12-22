import TVBoxData

public nonisolated extension ShowQuery {
    /// A query with just the parts `build` sets.
    init(_ build: (inout ShowQuery) -> Void) {
        self.init()
        build(&self)
    }
}

public nonisolated extension TmdbKeyword {
    /// A keyword as TMDB answers it.
    init(_ name: String, id: Int) {
        self = TmdbFixtures.decode(TmdbKeyword.self, ["id": id, "name": name])
    }
}
