import Foundation

/// Table, column, and query names of the tracking tables in the shared Supabase project.
nonisolated enum DataSchema {
    nonisolated enum Table {
        static let episodeWatched = "episode_watched"
        static let watchSummary = "episode_watched_show_summary"
        static let undatedSummary = "episode_watched_undated_summary"
        static let showRatings = "show_ratings"
        static let seasonRatings = "season_ratings"
        static let showStarted = "show_started"
        static let showDismissed = "show_watching_dismissed"
        static let showDropped = "show_dropped"
        static let showRewatches = "show_rewatches"
        static let watchlist = "watchlist"
        static let showLists = "show_lists"
        static let showListItems = "show_list_items"
        static let streamingChoices = "streaming_choices"
        static let popularShows = "popular_shows"
        static let seasonSplits = "season_splits"
        static let follows = "follows"
        static let users = "users"
        static let blocks = "blocks"
        static let memberReports = "member_reports"
        static let activityReactions = "activity_reactions"
    }

    nonisolated enum Column {
        static let id = "id"
        static let userID = "user_id"
        static let showID = "show_id"
        static let listID = "list_id"
        static let seasonNumber = "season_number"
        static let episodeNumber = "episode_number"
        static let addedAt = "added_at"
        static let position = "position"
        static let droppedAt = "dropped_at"
        static let startedAt = "started_at"
        static let dismissedAt = "dismissed_at"
        static let ratedAt = "rated_at"
        static let watchedAt = "watched_at"
        static let watchedAtUnknown = "watched_at_unknown"
        static let rewatchedAt = "rewatched_at"
        static let updatedAt = "updated_at"
        static let createdAt = "created_at"
        static let eventUserID = "event_user_id"
        static let eventKey = "event_key"
        static let showPosterPath = "show_poster_path"
        static let showTotalEpisodes = "show_total_episodes"
        static let episodeName = "episode_name"
        static let runtimeMinutes = "runtime_minutes"
        static let seasonName = "season_name"
        static let username = "username"
        static let avatarPath = "avatar_path"
        static let tmdbSeason = "tmdb_season"
        static let followerID = "follower_id"
        static let followedID = "followed_id"
        static let blockerID = "blocker_id"
        static let blockedID = "blocked_id"
        static let rank = "rank"
    }

    nonisolated enum Select {
        static let all = "*"
        static let withUsername = "*, users(username)"
        static let reaction = "event_user_id, event_key, user_id, emoji"
        static let listsWithCount = "*, show_list_items(count)"
        static let listCovers = "list_id, show_poster_path"
        static let listMembership = "list_id, show_lists!inner(user_id)"
        static let listOwnerFilter = "show_lists.user_id"
        static let seasonSplit = "tmdb_season, part_sizes"
        static let showSeasonSplit = "show_id, tmdb_season, part_sizes"
        static let privacy = "is_open, is_findable"
        static let member = "id, username, first_name, last_name, preferred_name, avatar_path, is_open"
    }

    /// The Realtime channel the group feed listens on, and the tables whose changes it hears.
    nonisolated enum Realtime {
        static let schema = "public"
        /// Each listener joins its own topic, so one stopping never removes another's channel.
        static let groupChannel = "group-activity-"
        static let groupTables = [
            Table.showRatings, Table.episodeWatched, Table.seasonRatings, Table.showStarted,
            Table.showDismissed, Table.showDropped, Table.follows
        ]
    }

    /// Where profile pictures are kept, and how; a year in caches is safe since every picture has its own name.
    nonisolated enum Pictures {
        static let bucket = "avatars"
        static let fileExtension = "jpg"
        static let contentType = "image/jpeg"
        static let cacheSeconds = "31536000"
    }

    nonisolated enum RPC {
        static let recordSeasonSplits = "record_season_splits"
        static let importWatchedEpisodes = "import_watched_episodes"
        static let reorderListItems = "reorder_list_items"
        static let askToFollow = "ask_to_follow"
        static let takeBackRequest = "take_back_follow_request"
        static let answerRequest = "answer_follow_request"
        static let removeFollower = "remove_follower"
        static let requestsToFollow = "requests_to_follow_me"
        static let peopleAsked = "people_i_asked_to_follow"
        static let followList = "follow_list"
        static let findMembers = "find_members"
        static let memberProfile = "member_profile"
    }

    nonisolated enum Param {
        static let query = "p_query"
        static let username = "p_username"
    }

    nonisolated enum EdgeFunction {
        static let streamingGuide = "streaming-guide"
        static let chartsAction = "charts"
        static let linksAction = "links"
    }

    nonisolated enum Conflict {
        static let userShow = "user_id,show_id"
        static let reaction = "event_user_id,event_key,user_id"
        static let userEpisode = "user_id,show_id,season_number,episode_number"
        static let userSeason = "user_id,show_id,season_number"
        static let listShow = "list_id,show_id"
    }

    static let episodeNullableColumns = [Column.showPosterPath, Column.showTotalEpisodes, Column.episodeName, Column.runtimeMinutes]
    static let seasonRatingNullableColumns = [Column.showPosterPath, Column.seasonName]
    static let showRowNullableColumns = [Column.showPosterPath]
    static let listItemNullableColumns = [Column.showPosterPath]

    static let serverManagedColumns: Set<String> = [Column.id, Column.createdAt]
}
