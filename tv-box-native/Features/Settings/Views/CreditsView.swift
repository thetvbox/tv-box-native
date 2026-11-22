import SwiftUI
import TVBoxDesignSystem

/// Where the app's show data comes from, with the attribution TMDB's terms ask for, like the Acknowledgements page in iOS Settings.
struct CreditsView: View {
    var body: some View {
        Form {
            Section {
                credit("The Movie Database (TMDB)", url: SettingsViewConstants.tmdbURL)
            } header: {
                SectionTitle("Shows and Artwork")
            } footer: {
                Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("TVmaze", url: SettingsViewConstants.tvmazeURL)
            } header: {
                SectionTitle("Air Dates")
            } footer: {
                Text("Episode air dates are corrected with TVmaze's schedule.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("JustWatch", url: SettingsViewConstants.justWatchURL)
            } header: {
                SectionTitle("Where Shows Stream")
            } footer: {
                Text("Streaming services come from JustWatch, through TMDB.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                credit("The OMDb API", url: SettingsViewConstants.omdbURL)
            } header: {
                SectionTitle("IMDb and Rotten Tomatoes Scores")
            }
        }
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func credit(_ title: LocalizedStringKey, url: URL?) -> some View {
        if let url {
            Link(destination: url) {
                LabeledContent(title) {
                    Image(systemName: SettingsViewConstants.externalLink)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(Text(title))
        }
    }
}

#Preview {
    NavigationStack { CreditsView() }
}
