import TVBoxData

/// The SF Symbol beside each of TMDB's TV genres, and the themes such as Horror that TMDB has no genre for.
public nonisolated enum GenreSymbol {
    static let other = "tv"
    private static let symbols = [
        PickTheme.horror: "eyes",
        PickTheme.thriller: "waveform.path.ecg",
        PickTheme.romance: "heart",
        SearchVocabulary.Genre.action: "figure.run",
        SearchVocabulary.Genre.animation: "paintpalette",
        SearchVocabulary.Genre.comedy: "face.smiling",
        SearchVocabulary.Genre.crime: "light.beacon.max",
        SearchVocabulary.Genre.documentary: "video",
        SearchVocabulary.Genre.drama: "theatermasks",
        SearchVocabulary.Genre.family: "figure.2.and.child.holdinghands",
        SearchVocabulary.Genre.kids: "teddybear",
        SearchVocabulary.Genre.mystery: "magnifyingglass",
        SearchVocabulary.Genre.news: "newspaper",
        SearchVocabulary.Genre.reality: "camera",
        SearchVocabulary.Genre.sciFi: "moon.stars",
        SearchVocabulary.Genre.soap: "bubbles.and.sparkles",
        SearchVocabulary.Genre.talk: "mic",
        SearchVocabulary.Genre.war: "building.columns",
        SearchVocabulary.Genre.western: "sun.dust"
    ]

    public static func name(for genre: TmdbGenre) -> String {
        symbols[genre.id] ?? other
    }
}
