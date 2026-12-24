import Foundation

/// The everyday words Search knows on every device: genres and themes by any name, places, languages, and the filler between them.
nonisolated enum SearchVocabulary {
    enum Meaning: Equatable {
        case genre(Int)
        case theme(String)
        case country(String)
        case language(String)
        /// The longest an episode should run, in minutes.
        case episodes(Int)
        case miniseries
        case ended
        case rated
        case years(When)
    }

    /// A stretch of years counted from now.
    enum When: Equatable {
        case recent, thisYear, lastYear, classic
    }

    private static let shortEpisode = 45
    private static let halfHour = 30

    /// TMDB's ids for its TV genres.
    enum Genre {
        static let action = 10_759
        static let animation = 16
        static let comedy = 35
        static let crime = 80
        static let documentary = 99
        static let drama = 18
        static let family = 10_751
        static let kids = 10_762
        static let mystery = 9_648
        static let news = 10_763
        static let reality = 10_764
        static let sciFi = 10_765
        static let soap = 10_766
        static let talk = 10_767
        static let war = 10_768
        static let western = 37
    }

    /// What a word or short phrase means, each written the way `key` writes it.
    static func meanings(of phrase: String) -> [Meaning]? {
        meanings[phrase]
    }

    /// Whether a theme is one the vocabulary leads to, such as "horror" or "heist".
    static func isTheme(_ name: String) -> Bool {
        meanings.values.contains { $0.contains(.theme(name)) }
    }

    static let meanings: [String: [Meaning]] = {
        var words: [String: [Meaning]] = [:]
        for (phrases, meaning) in genres + themes + occasions + places + kinds {
            for phrase in phrases.split(separator: ",") { words[String(phrase)] = meaning }
        }
        return words
    }()

    private static let genres: [(String, [Meaning])] = [
        ("action,adventure,adventures,action adventure,action packed", [.genre(Genre.action)]),
        ("animated,animation,cartoon,cartoons", [.genre(Genre.animation)]),
        ("comedy,comedies,funny,hilarious,comedic", [.genre(Genre.comedy)]),
        ("crime,crimes,cop,cops,detective,detectives,police", [.genre(Genre.crime)]),
        ("documentary,documentaries,docuseries,docu series,docs", [.genre(Genre.documentary)]),
        ("drama,dramas,dramatic", [.genre(Genre.drama)]),
        ("family,family friendly", [.genre(Genre.family)]),
        ("kids,children,childrens,kid,toddler,toddlers", [.genre(Genre.kids)]),
        ("mystery,mysteries,whodunit,whodunits,whodunnit", [.genre(Genre.mystery)]),
        ("news", [.genre(Genre.news)]),
        ("reality,reality tv", [.genre(Genre.reality)]),
        ("sci fi,scifi,science fiction,fantasy", [.genre(Genre.sciFi)]),
        ("soap,soaps,soap opera,soap operas,telenovela,telenovelas", [.genre(Genre.soap)]),
        ("talk show,talk shows,late night", [.genre(Genre.talk)]),
        ("war,politics,political,military", [.genre(Genre.war)]),
        ("western,westerns,cowboy,cowboys", [.genre(Genre.western)])
    ]

    private static let themes: [(String, [Meaning])] = [
        ("horror,horrors,scary,spooky,creepy,terrifying", [.theme("horror")]),
        ("thriller,thrillers,thrilling,suspense,suspenseful", [.theme("thriller")]),
        ("romance,romances,romantic,love story,love stories", [.theme("romance")]),
        ("rom com,rom coms,romcom,romcoms,romantic comedy,romantic comedies", [.genre(Genre.comedy), .theme("romance")]),
        ("true crime", [.theme("true crime")]),
        ("sitcom,sitcoms", [.genre(Genre.comedy), .theme("sitcom")]),
        ("superhero,superheroes,super hero,super heroes", [.theme("superhero")]),
        ("zombie,zombies", [.theme("zombie")]),
        ("vampire,vampires", [.theme("vampire")]),
        ("time travel", [.theme("time travel")]),
        ("spy,spies,espionage", [.theme("espionage")]),
        ("heist,heists", [.theme("heist")]),
        ("serial killer,serial killers", [.theme("serial killer")]),
        ("period drama,period dramas,costume drama,costume dramas", [.genre(Genre.drama), .theme("period drama")]),
        ("historical,history", [.theme("history")]),
        ("medical,hospital", [.theme("hospital")]),
        ("legal,courtroom,lawyer,lawyers", [.theme("lawyer")]),
        ("high school", [.theme("high school")]),
        ("teen,teens,teenage", [.theme("teenager")]),
        ("post apocalyptic,apocalyptic,apocalypse", [.theme("post-apocalyptic future")]),
        ("dystopian,dystopia", [.theme("dystopia")]),
        ("supernatural", [.theme("supernatural")]),
        ("cooking,food,baking", [.theme("cooking")]),
        ("game show,game shows", [.theme("game show")]),
        ("musical,musicals", [.theme("musical")]),
        ("christmas", [.theme("christmas")]),
        ("anime", [.genre(Genre.animation), .language("ja")]),
        ("feel good,feelgood,heartwarming,uplifting,wholesome,cozy,cosy,comforting,comfort,lighthearted", [.theme("feel good")]),
        ("light,light hearted,easy,easygoing,chill,relaxing,cheerful,happy", [.theme("feel good")]),
        ("gore,gory,bloody,violent,violence", [.theme("gore")]),
        ("sad,tearjerker,tearjerkers,tear jerker,heartbreaking,emotional,cry,cry over,cry to,crying", [.theme("sad")]),
        ("mind bending,mindbending,trippy,twisty,plot twists", [.theme("mind bending")]),
        ("dark comedy,dark comedies,black comedy,black comedies", [.genre(Genre.comedy), .theme("dark comedy")])
    ]

    /// When and with whom something is watched, which says nothing about what it is.
    private static let occasions: [(String, [Meaning])] = [
        ("date night,movie night,family night,girls night,game night,after work,before bed,rainy day,the weekend,this weekend", []),
        ("while cooking,while eating,while working,with my wife,with my husband,with my girlfriend,with my boyfriend,with my partner", []),
        ("with friends,with my friends,with my mom,with my dad,with my parents,on a plane,on the plane", [])
    ]

    private static let places: [(String, [Meaning])] = [
        ("british,uk,england,bbc", [.country("GB")]),
        ("american,usa", [.country("US")]),
        ("canadian,canada", [.country("CA")]),
        ("australian,australia,aussie", [.country("AU")]),
        ("irish,ireland", [.country("IE")]),
        ("indian,india", [.country("IN")]),
        ("mexican,mexico", [.country("MX")]),
        ("brazilian,brazil", [.country("BR")]),
        ("israeli,israel", [.country("IL")]),
        ("pakistani,pakistan", [.country("PK")]),
        ("korean,korea,south korean", [.language("ko")]),
        ("k drama,k dramas,kdrama,kdramas", [.genre(Genre.drama), .language("ko")]),
        ("japanese,japan", [.language("ja")]),
        ("chinese,china,mandarin", [.language("zh")]),
        ("c drama,c dramas,cdrama,cdramas", [.genre(Genre.drama), .language("zh")]),
        ("thai,thailand", [.language("th")]),
        ("english", [.language("en")]),
        ("spanish,spain", [.language("es")]),
        ("portuguese,portugal", [.language("pt")]),
        ("french,france", [.language("fr")]),
        ("german,germany", [.language("de")]),
        ("italian,italy", [.language("it")]),
        ("turkish,turkey", [.language("tr")]),
        ("danish,denmark", [.language("da")]),
        ("swedish,sweden", [.language("sv")]),
        ("norwegian,norway", [.language("no")]),
        ("dutch,netherlands", [.language("nl")]),
        ("polish,poland", [.language("pl")]),
        ("russian,russia", [.language("ru")]),
        ("arabic", [.language("ar")]),
        ("hindi,bollywood", [.language("hi")]),
        ("telugu,tollywood", [.language("te")]),
        ("tamil", [.language("ta")]),
        ("malayalam", [.language("ml")]),
        ("kannada", [.language("kn")]),
        ("bengali", [.language("bn")]),
        ("marathi", [.language("mr")]),
        ("punjabi", [.language("pa")]),
        ("urdu", [.language("ur")])
    ]

    private static let kinds: [(String, [Meaning])] = [
        ("short,short episodes,quick", [.episodes(shortEpisode)]),
        ("half hour,half an hour", [.episodes(halfHour)]),
        ("miniseries,mini series,limited series,limited", [.miniseries]),
        ("finished,ended,completed,complete,binge,bingeable,bingeworthy", [.ended]),
        ("best,top rated,highly rated,award winning,acclaimed", [.rated]),
        ("new,newest,latest,recent,recently", [.years(.recent)]),
        ("this year", [.years(.thisYear)]),
        ("last year", [.years(.lastYear)]),
        ("classic,classics,old,older,retro", [.years(.classic)])
    ]

    /// The names TMDB's keywords use for a theme people ask for in other words, mostly moods.
    static let otherNames = [
        "feel good": ["feel good", "heartwarming", "lighthearted", "comforting", "wholesome"],
        "sad": ["tearjerker", "sad", "grief", "melancholy"],
        "mind bending": ["mind bending", "plot twist", "psychological thriller", "surreal"],
        "dark comedy": ["dark comedy", "black comedy"]
    ]

    /// Words that say what follows is a request, not a title.
    static let asking: Set<String> = [
        "show", "shows", "series", "movie", "movies", "film", "films", "something", "anything", "about", "set", "find", "recommend",
        "suggest", "want", "watch", "programs", "programme", "programmes", "starring", "featuring"
    ]

    /// The words for films, which the app doesn't have, so it can say these are shows.
    static let films: Set<String> = ["movie", "movies", "film", "films"]

    /// Words that carry nothing to search by.
    static let filler: Set<String> = asking.union([
        "a", "an", "the", "i", "im", "id", "am", "me", "my", "we", "us", "you", "some", "any", "of", "for", "to", "in", "on", "with", "and",
        "or", "but", "from", "by", "at", "that", "thats", "this", "are", "is", "which", "who", "where", "really", "very", "too", "so",
        "please", "good", "great", "nice", "popular", "trending", "top", "tv", "television", "tonight", "need", "looking", "would", "like",
        "give", "can", "all", "more", "most", "kind", "type", "story", "stories", "episodes", "episode", "under", "less", "than",
        "since", "after", "before", "between", "until", "made", "streaming", "available", "only", "just", "ones", "one", "stuff", "has",
        "have", "wanna", "similar", "be", "it", "not", "no",
        "what", "whats", "should", "could", "do", "does", "did", "was", "were", "when", "how", "got", "get", "make", "makes",
        "feel", "feels", "feeling", "mood", "kinda", "sort", "there", "their", "them", "they", "he", "she", "his", "her", "stars",
        "played", "plays", "playing", "actor", "actress", "actors", "cast", "directed", "created", "written", "produced", "hosted",
        "role", "now", "today", "lot", "lots", "many", "much", "maybe", "if", "as",
        "been", "seen", "starred", "appeared", "appears", "acted", "ever", "while"
    ])

    /// Words that tell a story but say nothing about which one, so they're no theme by themselves.
    static let plain: Set<String> = [
        "people", "person", "guy", "guys", "man", "men", "woman", "women", "girl", "girls", "boy", "boys", "goes", "going", "went", "back",
        "stop", "stops", "over", "their", "split", "forced", "make", "makes", "making", "becomes", "gets", "getting", "tries", "trying",
        "finds", "takes", "comes", "lives", "living", "thing", "things", "called", "name", "start", "starts", "into", "other", "every"
    ]

    /// Words that turn the next genre or theme into one to leave out.
    static let negations: Set<String> = ["not", "no", "without", "except", "non", "nothing", "isnt", "arent", "dont", "minus"]

    /// Shorter names people use for services, by the name the app shows; the ones that are everyday words only count after "on".
    static let serviceNicknames = [
        "prime": "Prime Video", "amazon prime": "Prime Video", "disney plus": "Disney+", "hbo": "HBO Max", "hbo max": "HBO Max",
        "paramount plus": "Paramount+", "apple tv plus": "Apple TV"
    ]
    static let servicesAfterOn = [
        "amazon": "Prime Video", "disney": "Disney+", "max": "HBO Max", "paramount": "Paramount+", "apple": "Apple TV"
    ]

    /// Words as the vocabulary writes them: lower case, no accents or apostrophes, "+" as "plus", and everything else a space.
    static func key(_ text: String) -> String {
        let plain = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()
            .replacing("+", with: " plus")
            .filter { !apostrophes.contains($0) }
        return plain.map { $0.isLetter || $0.isNumber ? String($0) : " " }.joined()
            .split(separator: " ").joined(separator: " ")
    }

    private static let apostrophes: Set<Character> = ["'", "’", "‘"]
}
