import Foundation

/// What the importers look for in another tracker's files.
nonisolated enum ImportConstants {
    /// TV Time's GDPR export marks a first watch of an episode with keys starting this way.
    static let tvTimeWatchPrefix = "watch-episode-"
    /// TV Time's bulk type for episodes filled in behind a later one, whose time is when the bulk happened, not when they were watched.
    static let tvTimeFilledIn = "fill-previous"
    static let tvTimeTrue = "true"
    /// Turns TV Time's UTC time without a zone into an ISO 8601 one.
    static let utcSuffix = "Z"
    static let microsecondsPerSecond = 1_000_000.0
    static let traktEpisodeType = "episode"
    static let openingBrackets: Set<Character> = ["[", "{"]
    /// TV Time's tracking table inside its export, whatever folder the zip puts it in.
    static let tvTimeTrackingFile = "tracking-prod-records"
    /// A table needs a header and a row, and two columns, to be read by column.
    static let fewestTableRows = 2
    static let fewestTableColumns = 2
    /// The share of lines that must split into as many fields as the first for text to count as a table.
    static let evenRowShare = 0.8
    /// How much of a file is looked at to tell text from binary, and HTML from other text.
    static let sniffLength = 2_000
    static let littleEndianMark: UInt16 = 0xFEFF
    static let bigEndianMark: UInt16 = 0xFFFE
    static let byteOrderMarks: Set<UInt16> = [littleEndianMark, bigEndianMark]
    /// More than this share of a column's samples must be codes such as S01E02 for it to count as a code column.
    static let codeShare = 0.5
    static let controlShare = 0.01
    /// The most text handed to the on-device model at once, leaving room in its context for its instructions and answer.
    static let chunkCharacters = 1_500
    static let article = "the"
    /// How alike a name must be to a show's for a close match, allowing a typo or two.
    static let closeName = 0.75
    /// How many other shows a match that isn't clear offers to pick from.
    static let alternatives = 3
    /// How many rows are looked at to tell what a column holds.
    static let sampleRows = 20
    /// A line longer than this is a sentence, not a show's name.
    static let longestTitle = 80
    /// Lines that head a list in notes and screenshots rather than name a show.
    static let notTitles: Set<String> = [
        "watched", "tv", "tv shows", "shows", "my shows", "watch list", "watchlist", "up next", "continue watching", "history",
        "episodes", "seasons", "to watch", "done", "finished", "netflix", "hulu", "max", "hbo", "disney+", "apple tv", "prime video",
        "hbo max", "peacock", "paramount+", "share", "save", "visit", "search", "home", "profile", "settings", "menu", "more", "see all",
        "play", "resume", "trailer", "my list", "my stuff", "library", "new", "new & hot", "popular", "trending", "trending now", "top 10",
        "for you", "because you watched", "recently watched", "images", "image", "all", "news", "videos", "shopping", "imdb", "wikipedia",
        "cast", "overview", "details", "download", "downloads", "back", "close", "cancel", "follow", "like", "comment", "edit", "sort",
        "filter"
    ]
    /// A line with more words than this is a sentence or a tagline.
    static let mostTitleWords = 10
    /// What a table's kind column calls things that aren't TV.
    static let notTV = ["movie", "film", "short", "book", "game", "music", "podcast", "anime film", "concert"]
    /// Small words left around a show's name once its episodes and date are taken out, as in "S1E2 of Andor on May 3".
    static let connectors: Set<String> = ["on", "at", "in", "of", "from", "-", "and", "&"]
    /// How long the camera waits between looks: often enough to feel instant, and seldom enough to leave the phone cool.
    static let glancePauseMilliseconds = 600
    static let htmlMarkers = ["<html", "<body", "<table", "<!doctype html"]

    /// How a poster is recognized.
    nonisolated enum Poster {
        /// The most names looked up for one picture, how many of TMDB's answers to each are compared, and how many shows in all.
        static let searches = 5
        static let resultsPerSearch = 5
        static let candidates = 14
        /// How many of the nearest shows have their seasons' posters compared too.
        static let closeLooks = 3
        /// The furthest a photo of a poster looks from the real one; other shows' posters measured 0.99 and up, the same ones 0.42 to 0.74.
        static let samePoster = 0.85
        /// Words at least this share of the tallest are part of the title, when they come to a few lines.
        static let tallShare = 0.6
        static let titleLines = 2 ... 4
        /// How many times taller than the middle line a title stands.
        static let standout = 1.5
        static let middle = 2
        /// How many of the biggest phrases a glance through the camera looks up, and how many other shows are offered beside the best.
        static let glancePhrases = 2
        static let others = 6
    }

    nonisolated enum TVTimeColumn {
        static let key = "key"
        static let showID = "s_id"
        static let showName = "series_name"
        static let season = "season_number"
        static let seasonFallback = "s_no"
        static let episode = "episode_number"
        static let episodeFallback = "ep_no"
        static let special = "is_special"
        static let updatedAt = "updated_at"
        static let createdAt = "created_at"
        static let runtime = "runtime"
        static let bulkType = "bulk_type"
        static let required = [key, showID, showName]
    }
}
