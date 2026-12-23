import Foundation

/// Works out what a picture is before reading it: one show's poster, several shows, or a record of what was watched.
nonisolated struct PictureReader: Sendable {
    let claimReader: ClaimReader
    let posters: PosterFinder

    enum Reading: Equatable, Sendable {
        case show(PicturedShow)
        case claims([WatchClaim])
    }

    func read(_ picture: Picture) async -> Reading {
        let look = await claimReader.interpreter?.look(at: picture.data, words: picture.text.largestFirst)
        guard let look else { return await readByRules(picture) }
        switch look.kind {
        case .watched:
            return .claims(Self.claims(await claims(in: picture), seen: look.titles))
        case .poster:
            if let show = await posters.find(in: picture, named: look.titles) { return .show(show) }
            return .claims(Self.named(look.titles))
        case .shows, .other:
            return .claims(Self.named(look.titles))
        }
    }

    /// Without Apple Intelligence's eyes: a picture naming no episodes is tried as a poster first.
    private func readByRules(_ picture: Picture) async -> Reading {
        let claims = await claims(in: picture)
        let namesEpisodes = claims.contains { if case .episodes = $0.span { true } else { false } }
        if !namesEpisodes, let show = await posters.find(in: picture, named: []) { return .show(show) }
        return .claims(claims)
    }

    private func claims(in picture: Picture) async -> [WatchClaim] {
        await claimReader.read(DocumentReader.classify(picture.text.text)).claims
    }

    private static func named(_ titles: [String]) -> [WatchClaim] {
        titles.map { WatchClaim(title: $0, span: .unspecified) }
    }

    /// The words' claims about the shows seen, any show seen that they missed, and the rest kept only as guesses.
    private static func claims(_ claims: [WatchClaim], seen titles: [String]) -> [WatchClaim] {
        let isSeen = { (claim: WatchClaim) in titles.contains { TitleKey($0).isLike(TitleKey(claim.title)) } }
        let missed = titles.filter { title in !claims.contains { TitleKey(title).isLike(TitleKey($0.title)) } }
        return claims.map { isSeen($0) ? $0 : $0.guessed } + named(missed)
    }
}
