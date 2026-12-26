import Foundation
import TVBoxData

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
        let fame = log10(Double(credit.votes + PeopleConstants.fewestVotes))
        weight = fame * share * (isMade && isActor ? PeopleConstants.sideWorkShare : 1)
    }
}
