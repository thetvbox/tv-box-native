import Foundation

/// Dates, addresses, and links of the legal pages: the privacy policy, the terms of use, credits, and acknowledgements.
enum LegalConstants {
    static let bulletGlyph = "•"
    static let nonBreakingSpace = "\u{00A0}"
    static let privacyPolicyLastUpdated = "December 27, 2026"
    static let termsLastUpdated = "December 27, 2026"
    static let contactEmail = "ravipatitarunkumar@gmail.com"
    static let website = "https://thetvbox.github.io/"
    /// Opens the App Store on writing a review, for whoever wants to without being asked.
    static let reviewURL = URL(string: "https://apps.apple.com/app/id6838069543?action=write-review")
    static let contactURL = URL(string: "mailto:\(contactEmail)")
    static let acknowledgementsName = "Acknowledgements"
    static let acknowledgementsExtension = "json"
    static let tmdbLogo = "TMDBLogo"
    static let tmdbGreen = "TMDBGreen"
    static let tmdbBlue = "TMDBBlue"
    static let tmdbLogoHeight: CGFloat = 56
    static let tmdbURL = URL(string: "https://www.themoviedb.org/")
    static let tvmazeURL = URL(string: "https://www.tvmaze.com/")
    static let traktURL = URL(string: "https://trakt.tv/")
    static let justWatchURL = URL(string: "https://www.justwatch.com/")
    static let movieOfTheNightURL = URL(string: "https://www.movieofthenight.com/about/api")
    static let tvmazeLicense = "CC BY-SA 4.0"
    static let tvmazeLicenseURL = URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")
    static let externalLink = "arrow.up.forward.square"
}
