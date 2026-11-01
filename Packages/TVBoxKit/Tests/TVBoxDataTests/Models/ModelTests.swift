import Foundation
import Supabase
import Testing
import TVBoxData
import TVBoxTestSupport

struct ModelTests {
    private let userID = DataFixtures.userID
    private let show = ShowRef(id: 7, name: "Severance", posterPath: "/s.jpg")
    private let date = Date(timeIntervalSince1970: 1_000)

    @Test func everyRowTypeNamesItsTableAndTimestamp() {
        #expect(WatchlistItem.tableName == "watchlist")
        #expect(WatchlistItem.timestampColumn == "added_at")
        #expect(ShowDropped.tableName == "show_dropped")
        #expect(ShowDropped.timestampColumn == "dropped_at")
        #expect(ShowStarted.tableName == "show_started")
        #expect(ShowStarted.timestampColumn == "started_at")
        #expect(ShowDismissed.tableName == "show_watching_dismissed")
        #expect(ShowDismissed.timestampColumn == "dismissed_at")
        #expect(ShowRating.tableName == "show_ratings")
        #expect(ShowRating.timestampColumn == "rated_at")
    }

    @Test func draftsCarryTheShowAndTheUser() {
        let watchlist = WatchlistItem.draft(userID: userID, show: show, at: date)
        #expect(watchlist.showID == 7)
        #expect(watchlist.showName == "Severance")
        #expect(watchlist.showPosterPath == "/s.jpg")
        #expect(watchlist.userID == userID)
        #expect(watchlist.addedAt == date)

        let dropped = ShowDropped.draft(userID: userID, show: show, at: date)
        #expect(dropped.droppedAt == date)
        #expect(dropped.showID == 7)

        let started = ShowStarted.draft(userID: userID, show: show, totalEpisodes: 9, at: date)
        #expect(started.showTotalEpisodes == 9)
        #expect(started.startedAt == date)

        let dismissed = ShowDismissed.draft(userID: userID, showID: 7, at: date)
        #expect(dismissed.dismissedAt == date)

        let rating = ShowRating.draft(userID: userID, show: show, rating: 4.5, at: date)
        #expect(rating.rating == 4.5)
        #expect(rating.ratedAt == date)

        let season = SeasonRating.draft(userID: userID, show: show, season: SeasonRef(number: 2, name: "Two"), rating: 3, at: date)
        #expect(season.seasonNumber == 2)
        #expect(season.seasonName == "Two")

        let rewatch = ShowRewatch.draft(userID: userID, show: show, at: date)
        #expect(rewatch.rewatchedAt == date)

        let item = ShowListItem.draft(listID: UUID(), show: show, at: date)
        #expect(item.showName == "Severance")
    }

    @Test func eachDraftGetsItsOwnID() {
        let first = WatchlistItem.draft(userID: userID, show: show, at: date)
        let second = WatchlistItem.draft(userID: userID, show: show, at: date)
        #expect(first.id != second.id)
    }

    @Test func anEpisodeDraftKeepsTheEpisodeDetails() {
        let info = EpisodeInfo(key: EpisodeKey(season: 2, episode: 3), name: "Hello", runtimeMinutes: 52)
        let row = EpisodeWatched.draft(userID: userID, show: show, totalEpisodes: 19, episode: info, at: date, dateUnknown: true)

        #expect(row.key == EpisodeKey(season: 2, episode: 3))
        #expect(row.episodeName == "Hello")
        #expect(row.runtimeMinutes == 52)
        #expect(row.showTotalEpisodes == 19)
        #expect(row.watchedAtUnknown)
        #expect(row.createdAt == date)
    }

    @Test func episodesOrderBySeasonThenEpisode() {
        let keys = [EpisodeKey(season: 2, episode: 1), EpisodeKey(season: 1, episode: 9), EpisodeKey(season: 1, episode: 2)]
        #expect(keys.sorted() == [EpisodeKey(season: 1, episode: 2), EpisodeKey(season: 1, episode: 9), EpisodeKey(season: 2, episode: 1)])
    }

    @Test func rowsEncodeWithTheServersColumnNames() throws {
        let row = WatchlistItem.draft(userID: userID, show: show, at: date)
        let data = try PostgrestClient.Configuration.jsonEncoder.encode(row)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["user_id"] as? String == userID.uuidString)
        #expect(object["show_id"] as? Int == 7)
        #expect(object["show_name"] as? String == "Severance")
        #expect(object["show_poster_path"] as? String == "/s.jpg")
        #expect(object["added_at"] != nil)
    }

    @Test func aJoinedRowReadsTheUsername() {
        let fields = DataFixtures.watchlistFields(show: 1).merging(["users": ["username": "grace"]]) { first, _ in first }
        let joined = DataFixtures.decode(WithUser<WatchlistItem>.self, fields)
        #expect(joined.username == "grace")
        #expect(joined.row.showID == 1)
    }

    @Test func aJoinedRowWithoutAUserHasNoUsername() {
        let joined = DataFixtures.decode(WithUser<WatchlistItem>.self, DataFixtures.watchlistFields(show: 1))
        #expect(joined.username == nil)
    }

    @Test func joinedRowsCompareByContent() {
        let item = DataFixtures.watchlistItem(show: 1)
        #expect(WithUser(row: item, username: "a") == WithUser(row: item, username: "a"))
        #expect(WithUser(row: item, username: "a") != WithUser(row: item, username: "b"))
    }

    @Test func aProviderListItemFallsBackToItsGlobalPriority() {
        let item = TmdbFixtures.decode(TmdbProviderListItem.self, [
            "provider_id": 1, "provider_name": "A", "logo_path": NSNull(), "display_priority": 7, "display_priorities": ["US": 2]
        ])
        #expect(item.priority(in: "US") == 2)
        #expect(item.priority(in: "GB") == 7)
    }

    @Test func aListSummaryHoldsItsList() {
        let list = DataFixtures.list(name: "Favourites")
        let summary = ShowListSummary(list: list, itemCount: 4)
        #expect(summary.list == list)
        #expect(summary.itemCount == 4)
    }

    @Test func limitsMatchPostgrestsCap() {
        #expect(DataLimits.postgrestMaxRowsPerRequest == 1_000)
        #expect(DataLimits.activityFetch > DataLimits.groupActivityFetch)
    }
}
