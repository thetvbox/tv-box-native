import Foundation
import TVBoxData

/// One thing understood from a search in plain words; each is a chip the member can take off.
public nonisolated enum SearchTerm: Hashable, Identifiable, Sendable {
    /// A show named as the model, as in "something like Shōgun".
    case like(String)
    /// Someone in it or behind it.
    case person(TmdbPerson)
    case genre(TmdbGenre)
    /// What it's about, by the name of TMDB's keyword, such as "horror", which TMDB has no TV genre for.
    case theme(String)
    /// A streaming service, by TMDB's name for it.
    case service(String)
    /// An ISO country code, such as "GB".
    case country(String)
    /// An ISO language code, such as "ko".
    case language(String)
    case years(from: Int?, to: Int?)
    case episodesUnder(Int)
    case miniseries
    case ended
    case rated(Double)
    /// A genre or theme to leave out, as in "not scary".
    indirect case without(SearchTerm)

    public var id: Self { self }

    /// The term as its chip says it: "Horror", "From United Kingdom", "2010–2019", "No Horror".
    public var title: String {
        switch self {
        case let .like(name): String(localized: "Like \(name == name.lowercased() ? name.localizedCapitalized : name)", bundle: .module)
        case let .person(person): person.name
        case let .genre(genre): genre.name
        case let .theme(name): name.localizedCapitalized
        case let .service(name): String(localized: "On \(ServiceName.display(name))", bundle: .module)
        case let .country(code):
            String(localized: "From \(Locale.current.localizedString(forRegionCode: code) ?? code)", bundle: .module)
        case let .language(code):
            String(localized: "In \(Locale.current.localizedString(forLanguageCode: code) ?? code)", bundle: .module)
        case let .years(from, to): Self.span(from, to)
        case let .episodesUnder(minutes): String(localized: "Episodes under \(minutes) min", bundle: .module)
        case .miniseries: String(localized: "Miniseries", bundle: .module)
        case .ended: String(localized: "Finished", bundle: .module)
        case let .rated(score):
            String(localized: "Rated \(score, format: .number.precision(.fractionLength(1)))+", bundle: .module)
        case let .without(term): String(localized: "No \(term.title)", bundle: .module)
        }
    }

    private static func span(_ from: Int?, _ to: Int?) -> String {
        switch (from, to) {
        case let (from?, to?) where from == to: String(from)
        case let (from?, to?): "\(String(from))–\(String(to))"
        case let (from?, nil): String(localized: "Since \(String(from))", bundle: .module)
        case let (nil, to?): String(localized: "Before \(String(to + 1))", bundle: .module)
        case (nil, nil): String(localized: "Any Year", bundle: .module)
        }
    }

    var isGenre: Bool { kind == .genre }

    var isPerson: Bool { kind == .person }

    var isTheme: Bool { kind == .theme }

    /// Only a genre or a theme can be asked to stay out.
    var canBeLeftOut: Bool {
        switch self {
        case .genre, .theme: true
        default: false
        }
    }

    /// The sort of thing it is, for telling two of a kind apart and which says the least.
    enum Kind {
        case like, person, genre, theme, service, country, language, years, length, miniseries, ended, rated, without
    }

    private var kind: Kind {
        switch self {
        case .like: .like
        case .person: .person
        case .genre: .genre
        case .theme: .theme
        case .service: .service
        case .country: .country
        case .language: .language
        case .years: .years
        case .episodesUnder: .length
        case .miniseries: .miniseries
        case .ended: .ended
        case .rated: .rated
        case .without: .without
        }
    }

    private static let single: Set<Kind> = [.like, .country, .language, .years, .length, .rated]
    private static let leastTelling: [Kind] = [
        .rated, .length, .ended, .miniseries, .years, .language, .country, .service, .genre, .theme
    ]

    /// What a search can only have one of, so what was read for certain wins over a guess at the same thing; nil when it can have many.
    var onlyOne: Kind? {
        Self.single.contains(kind) ? kind : nil
    }

    /// How much it says about the show wanted, for letting the least go first when nothing fits; nil for what can't be let go.
    var importance: Int? {
        Self.leastTelling.firstIndex(of: kind)
    }
}

public nonisolated extension [SearchTerm] {
    /// These terms with a guess's added, leaving out anything already here or that a search can only have one of.
    func adding(_ guesses: [SearchTerm]) -> [SearchTerm] {
        guesses.reduce(into: self) { terms, guess in
            let taken = guess.onlyOne.map { kind in terms.contains { $0.onlyOne == kind } } ?? false
            guard !taken, !terms.contains(guess), !terms.contains(.without(guess)) else { return }
            terms.append(guess)
        }
    }
}
