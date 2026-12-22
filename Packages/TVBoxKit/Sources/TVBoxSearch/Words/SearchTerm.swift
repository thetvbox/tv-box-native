import Foundation
import TVBoxData

/// One thing understood from a search in plain words; each is a chip the member can take off.
public nonisolated enum SearchTerm: Hashable, Identifiable, Sendable {
    /// A show named as the model, as in "something like Shōgun".
    case like(String)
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
        case let .like(name): String(localized: "Like \(name)", bundle: .module)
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

    /// Only a genre or a theme can be asked to stay out.
    var canBeLeftOut: Bool {
        switch self {
        case .genre, .theme: true
        default: false
        }
    }

    /// What a search can only have one of, so what was read for certain wins over a guess at the same thing; nil when it can have many.
    var onlyOne: String? {
        switch self {
        case .like: "like"
        case .country: "country"
        case .language: "language"
        case .years: "years"
        case .episodesUnder: "length"
        case .rated: "rated"
        default: nil
        }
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
