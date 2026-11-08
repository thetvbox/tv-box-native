import Foundation
import Supabase
import TVBoxData

/// Ready-made tracking rows, built the way the app gets them: by decoding the server's JSON.
public enum DataFixtures {
    public static let userID = StubJSON.userID
    public static let otherUserID = UUID(uuidString: "22222222-2222-2222-2222-222222222222") ?? UUID()
    public static let defaultDate = "2026-01-01T00:00:00Z"
    private static let runtimePerEpisode = 40
    private static let streamerID = 8

    public static func date(_ text: String) -> Date {
        guard let date = try? Date(text, strategy: .iso8601) else { preconditionFailure("Invalid fixture date \(text)") }
        return date
    }

    public static func json(_ fields: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8)
        else { preconditionFailure("Fixture is not valid JSON") }
        return text
    }

    public static func decode<Value: Decodable>(_ type: Value.Type, _ fields: [String: Any]) -> Value {
        decode(type, json: json(fields))
    }

    public static func decode<Value: Decodable>(_ type: Value.Type, json text: String) -> Value {
        do {
            return try PostgrestClient.Configuration.jsonDecoder.decode(type, from: Data(text.utf8))
        } catch {
            preconditionFailure("Fixture does not decode as \(type): \(error)")
        }
    }

    private static func show(_ id: Int, _ name: String, poster: String? = "/poster.jpg") -> [String: Any] {
        ["show_id": id, "show_name": name, "show_poster_path": poster as Any? ?? NSNull()]
    }

    private static func base(user: UUID, show id: Int, name: String, extra: [String: Any]) -> [String: Any] {
        var fields = show(id, name)
        fields["id"] = UUID().uuidString
        fields["user_id"] = user.uuidString
        return fields.merging(extra) { _, new in new }
    }

    public static func watchlistFields(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        at: String = defaultDate
    ) -> [String: Any] {
        base(user: user, show: id, name: name, extra: ["added_at": at])
    }

    public static func watchlistItem(user: UUID = userID, show id: Int, name: String = "Show", at: String = defaultDate) -> WatchlistItem {
        decode(WatchlistItem.self, watchlistFields(user: user, show: id, name: name, at: at))
    }

    public static func dropped(user: UUID = userID, show id: Int, name: String = "Show", at: String = defaultDate) -> ShowDropped {
        decode(ShowDropped.self, base(user: user, show: id, name: name, extra: ["dropped_at": at]))
    }

    public static func started(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        total: Int? = 10,
        at: String = defaultDate
    ) -> ShowStarted {
        let extra: [String: Any] = ["started_at": at, "show_total_episodes": total as Any? ?? NSNull()]
        return decode(ShowStarted.self, base(user: user, show: id, name: name, extra: extra))
    }

    public static func dismissed(user: UUID = userID, show id: Int, at: String = defaultDate) -> ShowDismissed {
        decode(ShowDismissed.self, ["id": UUID().uuidString, "user_id": user.uuidString, "show_id": id, "dismissed_at": at])
    }

    public static func showRating(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        rating: Double = 4,
        at: String = defaultDate
    ) -> ShowRating {
        decode(ShowRating.self, base(user: user, show: id, name: name, extra: ["rating": rating, "rated_at": at]))
    }

    public static func seasonRating(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        season: Int = 1,
        rating: Double = 4,
        at: String = defaultDate
    ) -> SeasonRating {
        decode(SeasonRating.self, base(user: user, show: id, name: name, extra: [
            "season_number": season, "season_name": "Season \(season)", "rating": rating, "rated_at": at
        ]))
    }

    public static func rewatch(user: UUID = userID, show id: Int, name: String = "Show", at: String = defaultDate) -> ShowRewatch {
        decode(ShowRewatch.self, base(user: user, show: id, name: name, extra: ["rewatched_at": at]))
    }

    public static func episodeFields(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        season: Int = 1,
        episode: Int = 1,
        at: String = defaultDate,
        unknown: Bool = false,
        runtime: Int? = 40,
        total: Int? = 10
    ) -> [String: Any] {
        base(user: user, show: id, name: name, extra: [
            "show_total_episodes": total as Any? ?? NSNull(),
            "season_number": season,
            "episode_number": episode,
            "episode_name": "Episode \(episode)",
            "watched_at": at,
            "watched_at_unknown": unknown,
            "runtime_minutes": runtime as Any? ?? NSNull(),
            "created_at": defaultDate
        ])
    }

    public static func episode(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        season: Int = 1,
        episode: Int = 1,
        at: String = defaultDate,
        unknown: Bool = false,
        runtime: Int? = 40,
        total: Int? = 10
    ) -> EpisodeWatched {
        decode(EpisodeWatched.self, episodeFields(
            user: user, show: id, name: name, season: season, episode: episode, at: at, unknown: unknown, runtime: runtime, total: total
        ))
    }

    public static func list(id: UUID = UUID(), user: UUID = userID, name: String = "Favourites", description: String? = nil) -> ShowList {
        decode(ShowList.self, listFields(id: id, user: user, name: name, description: description))
    }

    public static func listFields(
        id: UUID = UUID(),
        user: UUID = userID,
        name: String = "Favourites",
        description: String? = nil
    ) -> [String: Any] {
        [
            "id": id.uuidString,
            "user_id": user.uuidString,
            "name": name,
            "description": description as Any? ?? NSNull(),
            "created_at": defaultDate,
            "updated_at": defaultDate
        ]
    }

    public static func listItem(list: UUID, show id: Int, name: String = "Show", at: String = defaultDate) -> ShowListItem {
        decode(ShowListItem.self, listItemFields(list: list, show: id, name: name, at: at))
    }

    public static func listItemFields(list: UUID, show id: Int, name: String = "Show", at: String = defaultDate) -> [String: Any] {
        ["id": UUID().uuidString, "list_id": list.uuidString, "added_at": at].merging(show(id, name)) { first, _ in first }
    }

    public static func streamingOverride(show id: Int, provider: String = "Netflix", by: UUID? = userID) -> StreamingOverride {
        decode(StreamingOverride.self, overrideFields(show: id, provider: provider, by: by))
    }

    public static func overrideFields(show id: Int, provider: String = "Netflix", by: UUID? = userID) -> [String: Any] {
        [
            "id": UUID().uuidString,
            "show_id": id,
            "provider_id": streamerID,
            "provider_name": provider,
            "provider_logo_path": "/logo.jpg",
            "updated_by": by?.uuidString as Any? ?? NSNull(),
            "updated_at": defaultDate
        ]
    }

    public static func member(id: UUID = UUID(), username: String, firstName: String? = nil, displayName: String? = nil) -> Member {
        decode(Member.self, [
            "id": id.uuidString, "username": username, "first_name": firstName as Any? ?? NSNull(), "last_name": NSNull(),
            "preferred_name": displayName as Any? ?? NSNull(), "avatar_path": NSNull(), "created_at": defaultDate
        ])
    }

    public static func follow(follower: UUID, followed: UUID, at: String = defaultDate) -> Follow {
        decode(Follow.self, [
            "id": UUID().uuidString, "follower_id": follower.uuidString, "followed_id": followed.uuidString, "created_at": at
        ])
    }

    public static func showSummary(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        watched: Int = 3,
        total: Int? = 10,
        lastWatchedAt: String = defaultDate,
        unknown: Bool = false
    ) -> ShowWatchSummary {
        decode(ShowWatchSummary.self, [
            "user_id": user.uuidString, "show_id": id, "show_name": name, "show_poster_path": NSNull(), "watched_count": watched,
            "total_episodes": total as Any? ?? NSNull(), "last_watched_at": lastWatchedAt, "last_watched_at_unknown": unknown,
            "runtime_minutes_sum": watched * runtimePerEpisode
        ])
    }

    public static func undatedSummary(
        user: UUID = userID,
        show id: Int,
        name: String = "Show",
        count: Int = 1,
        seasons: [Int] = [1],
        soleSeason: Int? = 1,
        soleEpisode: Int? = 1,
        addedAt: String = defaultDate
    ) -> UndatedShowWatchSummary {
        decode(UndatedShowWatchSummary.self, [
            "user_id": user.uuidString, "show_id": id, "show_name": name, "show_poster_path": NSNull(), "episode_count": count,
            "seasons": seasons, "sole_season_number": soleSeason as Any? ?? NSNull(),
            "sole_episode_number": soleEpisode as Any? ?? NSNull(), "added_at": addedAt
        ])
    }
}
