import SwiftUI
import TVBoxDesignSystem

/// Where the show data comes from, with each source's required attribution, then the open-source acknowledgements.
struct CreditsView: View {
    var body: some View {
        Form {
            Section {
                TMDBLogo()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } footer: {
                Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                    .foregroundStyle(Palette.secondaryText)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
            Section {
                credit("The Movie Database (TMDB)", url: LegalConstants.tmdbURL)
            } header: {
                SectionTitle("Shows and Artwork")
            } footer: {
                Text("Show and episode details, posters, and cast come from TMDB.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("Streaming Availability API", url: LegalConstants.movieOfTheNightURL)
                credit("JustWatch", url: LegalConstants.justWatchURL)
            } header: {
                SectionTitle("Where Shows Stream")
            } footer: {
                Text("""
                    Streaming availability information is provided by Streaming Availability API by Movie of the Night. \
                    Streaming services also come from JustWatch, through TMDB.
                    """)
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("TVmaze", url: LegalConstants.tvmazeURL)
            } header: {
                SectionTitle("Air Dates")
            } footer: {
                Text("Episode air dates are corrected with TVmaze's schedule, used under \(licenseLink).")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("Trakt", url: LegalConstants.traktURL)
                credit("The OMDb API", url: LegalConstants.omdbURL)
                credit("Wikidata", url: LegalConstants.wikidataURL)
            } header: {
                SectionTitle("IMDb and Rotten Tomatoes Scores")
            } footer: {
                Text("""
                    TV Box uses Trakt but is not endorsed or certified by Trakt.

                    Show names, artwork, and the names and logos of streaming services, IMDb, and Rotten Tomatoes belong \
                    to their owners and appear only to identify them. TV Box isn't affiliated with or endorsed by any of them.
                    """)
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                NavigationLink("Acknowledgements") {
                    AcknowledgementsView()
                }
                .accessibilityIdentifier(AccessibilityID.Settings.acknowledgements)
            } footer: {
                Text("Open-source software TV Box is built with, and its licenses.")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .navigationTitle("Credits")
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
    }

    /// TVmaze's license, linked on the text since markdown can't link an interpolated address.
    private var licenseLink: AttributedString {
        var link = AttributedString(LegalConstants.tvmazeLicense)
        link.link = LegalConstants.tvmazeLicenseURL
        return link
    }

    @ViewBuilder
    private func credit(_ title: LocalizedStringKey, url: URL?) -> some View {
        if let url {
            Link(destination: url) {
                LabeledContent(title) {
                    Image(systemName: LegalConstants.externalLink)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(Text(title))
        }
    }
}

/// TMDB's stacked logo in its own green-to-blue, as its attribution guidelines show it.
private struct TMDBLogo: View {
    @ScaledMetric(relativeTo: .largeTitle) private var height = LegalConstants.tmdbLogoHeight

    var body: some View {
        Image(LegalConstants.tmdbLogo)
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .foregroundStyle(
                LinearGradient(
                    colors: [Color(LegalConstants.tmdbGreen), Color(LegalConstants.tmdbBlue)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .accessibilityLabel("The Movie Database (TMDB)")
    }
}

#Preview {
    NavigationStack { CreditsView() }
}
