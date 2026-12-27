import Foundation
import TVBoxData

/// Someone without an account being asked for one, and doing what they'd tapped once they have it.
extension ShowDetailModel {
    /// Whether a change can be made now; someone without an account is asked to sign in for it instead.
    func isAllowed(_ action: AccountAction) -> Bool {
        library.allows(action, for: show?.ref ?? ShowRef(id: showID, name: "", posterPath: nil))
    }

    /// Whether something that only makes sense with an account, such as the lists, may open; it asks for one when it can't.
    public func mayOpenWithAccount() -> Bool {
        isAllowed(.look)
    }

    /// Does what someone had tapped here before they signed in, once everything about the show and their account is known.
    func finishWhatWasTapped() async {
        guard !library.isVisitors, let action = library.gate?.take(for: showID) else { return }
        await carryOut(action)
    }

    /// Does what was tapped before signing in, leaving alone whatever the account already had.
    private func carryOut(_ action: AccountAction) async {
        guard !isDone(action) else { return }
        switch action {
        case .start:
            await startWatching()
        case .save:
            await toggleWatchlist()
        case .rate(let rating):
            await rate(rating)
        case .rateSeason(let season, let rating):
            await rateSeason(season, rating: rating)
        case .mark(let episode, let date):
            await markWatched(episode, on: date)
        case .markUpTo(let episode):
            await selectSeason(episode.seasonNumber)
            await markWatchedUpTo(episode)
        case .markSeason(let season, let date):
            await selectSeason(season)
            await markSeasonWatched(on: date)
        case .markAll(let date):
            await markAllWatched(on: date)
        case .look:
            break
        }
    }

    /// Whether the account already has what was tapped, so nothing is added twice.
    private func isDone(_ action: AccountAction) -> Bool {
        switch action {
        case .start: !library.canStart(showID: showID)
        case .save: isOnWatchlist || isUnderWay
        case .mark(let episode, _): watchedKeys.contains(episode.key)
        default: false
        }
    }
}
