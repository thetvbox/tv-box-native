import Foundation
import TVBoxData

/// What someone did on a show, said under its poster.
public nonisolated enum ShowRole: Equatable, Sendable {
    /// A part they played, by the character's name.
    case played(String)
    /// On it as themselves, as a host or a contestant is.
    case themselves
    /// Work behind the camera, in TMDB's words, such as "Creator".
    case job(String)

    public var title: String {
        switch self {
        case let .played(character): String(localized: "as \(character)", bundle: .module)
        case .themselves: String(localized: "as themselves", bundle: .module)
        case let .job(name): name
        }
    }
}

/// Someone's shows from TMDB's credits, the ones they're known for first and passing appearances left out.
nonisolated struct PersonShows {
    let shows: [TmdbShowSummary]
    let roles: [Int: ShowRole]

    init(_ credits: TmdbTVCredits, of person: TmdbPerson) {
        let isActor = person.isActor
        var best: [Int: Credit] = [:]
        // Someone looked for as a show's maker is wanted for what they made, not for the parts they played.
        let wantsMade = person.department == PeopleConstants.maker && !credits.crew.isEmpty
        let acted = (wantsMade ? [] : credits.cast).map { Credit($0, isMade: false, isActor: isActor) }
        let made = credits.crew.filter { !isActor || PeopleConstants.mainJobs.contains($0.job ?? "") }
            .sorted { Self.rank($0.job) < Self.rank($1.job) }
            .map { Credit($0, isMade: true, isActor: isActor) }
        let all = acted + made
        let main = all.filter { !$0.isPassing }
        for credit in main.isEmpty ? all : main where credit.weight > best[credit.show.id]?.weight ?? 0 {
            best[credit.show.id] = credit
        }
        let ranked = best.values.sorted { ($0.weight, $1.show.name) > ($1.weight, $0.show.name) }
        shows = ranked.map(\.show)
        roles = best.compactMapValues(\.role)
    }

    /// A creator says more than a producer when someone was both.
    private static func rank(_ job: String?) -> Int {
        PeopleConstants.mainJobs.firstIndex(of: job ?? "") ?? PeopleConstants.mainJobs.count
    }
}

/// One credit weighed by how much of the show they were in and how many people know it.
private nonisolated struct Credit {
    let show: TmdbShowSummary
    let role: ShowRole?
    let weight: Double
    /// A guest spot as themselves, such as a night on a talk show.
    let isPassing: Bool

    init(_ credit: TmdbTVCredit, isMade: Bool, isActor: Bool) {
        show = credit.show
        let character = credit.character ?? ""
        let isSelf = !isMade && PeopleConstants.selfWords.contains { SearchVocabulary.key(character).hasPrefix($0) }
        let genres = Set(credit.show.genreIDs ?? [])
        let isTalk = !genres.isDisjoint(with: PeopleConstants.talkGenres)
        isPassing = !isMade && (isSelf || (isTalk && character.isEmpty)) && credit.episodes < PeopleConstants.regularEpisodes
        role = if isMade {
            credit.job.map(ShowRole.job)
        } else if isSelf {
            .themselves
        } else {
            character.isEmpty ? nil : .played(character)
        }
        let presence = Double(min(credit.episodes, PeopleConstants.regularEpisodes)) / Double(PeopleConstants.regularEpisodes)
        let share = PeopleConstants.guestShare + (1 - PeopleConstants.guestShare) * presence
        let fame = log10(Double(credit.votes + PeopleConstants.regularEpisodes))
        weight = fame * share * (isMade && isActor ? PeopleConstants.sideWorkShare : 1)
    }
}

nonisolated enum PeopleConstants {
    /// The jobs that make a show someone's own, the most telling first.
    static let mainJobs = ["Creator", "Director", "Writer", "Executive Producer"]
    /// How someone found through a show they created is marked.
    static let maker = "Creator"
    static let selfWords = ["self", "himself", "herself", "themselves", "themself"]
    static let talkGenres: Set<Int> = [SearchVocabulary.Genre.talk, SearchVocabulary.Genre.news]
    /// This many episodes makes someone a regular rather than a guest.
    static let regularEpisodes = 10
    static let guestShare = 0.3
    /// How much an actor's work behind the camera counts beside their parts.
    static let sideWorkShare = 0.7
    static let nameLengths = 2 ... 4
    static let mostGuesses = 8
    static let shortestSurname = 5
    /// How alike a name typed and a real one must be to be the same person or show.
    static let sameName = 0.82
    static let shelfLimit = 10
    static let shortestShelfSearch = 3
    static let longestShelfSearch = 4
    static let mostCreators = 1
    static let factChecks = 40
}
