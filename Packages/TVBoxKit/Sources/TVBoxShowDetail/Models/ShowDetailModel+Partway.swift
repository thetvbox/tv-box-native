import Foundation
import TVBoxData

/// Saying where someone already is in a show they've just started, so what they saw long ago needn't be marked one by one.
public extension ShowDetailModel {
    /// Offered while a started show has nothing marked and more than one episode is out.
    var mayBePartway: Bool {
        guard phase == .loaded, tracking.isNowWatching, tracking.watchedCount == 0 else { return false }
        let seasons = seasonsOut
        return seasons.count > 1 || seasons.first.flatMap(episodesOut).map { $0.count > 1 } == true
    }

    /// The seasons with something out, by number.
    var seasonsOut: [Int] {
        let first = realSeasons.first?.seasonNumber
        return realSeasons.filter { season in
            let number = season.seasonNumber
            guard let airDate = season.airDate else { return number == first || laterSeasonHasAired(after: number) }
            return !AirDates.isFuture(airDate, now: services.now())
        }
        .map(\.seasonNumber)
    }

    /// A season's episodes that are out, or nil until they've been read.
    func episodesOut(inSeason number: Int) -> [TmdbEpisode]? {
        seasonDetails[number].map { airedForBulk($0.episodes) }
    }

    /// Reads a season's episodes without turning the page to it.
    func readEpisodes(ofSeason number: Int) async {
        if seasonDetails[number] == nil { await loadSeason(number) }
    }

    /// Why a season's episodes couldn't be read.
    func readingError(ofSeason number: Int) -> String? {
        seasonErrors[number]
    }

    /// How many episodes come before one and aren't marked yet.
    func unwatchedCount(before next: EpisodeKey) -> Int {
        let watched = watchedKeys
        let earlier = realSeasons.filter { $0.seasonNumber < next.season }.reduce(0) { count, season in
            let unwatched = episodesOut(inSeason: season.seasonNumber).map { $0.count { !watched.contains($0.key) } }
            return count + (unwatched ?? season.episodeCount - watched.count { $0.season == season.seasonNumber })
        }
        return earlier + (episodesOut(inSeason: next.season) ?? []).count { $0.key < next && !watched.contains($0.key) }
    }

    /// Marks everything before the episode someone is on, with no date and one undo, and turns the page to its season; true if it saved.
    func markWatched(before next: EpisodeKey) async -> Bool {
        guard !isMarkingAll else { return false }
        isMarkingAll = true
        defer { isMarkingAll = false }
        errorMessage = nil
        do {
            let seasons = try await loadSeasons(realSeasons.map(\.seasonNumber).filter { $0 <= next.season })
            await markNew(airedForBulk(seasons.flatMap(\.episodes)).filter { $0.key < next }, on: .unknown)
        } catch {
            errorMessage = String(localized: "Couldn't load every season's episodes. Try again.", bundle: .module)
        }
        guard errorMessage == nil else { return false }
        selectedSeason = next.season
        return true
    }

    /// Marks everything that's out, with no date; true if it saved.
    func markAllCaughtUp() async -> Bool {
        errorMessage = nil
        await markAllWatched(on: .unknown)
        return errorMessage == nil
    }
}
