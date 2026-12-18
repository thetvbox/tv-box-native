import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// What a history file will add, show by show, with the titles TMDB didn't know, and Import at the bottom.
struct ImportReviewList: View {
    let review: ImportReview
    let isImporting: Bool
    let onImport: () -> Void
    let onChooseAnother: () -> Void

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text("^[\(review.episodeCount) episode](inflect: true) from ^[\(review.shows.count) show](inflect: true)")
                        .font(.title3.weight(.bold))
                    Text("From \(review.source.name)")
                        .foregroundStyle(Palette.secondaryText)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.summary)
            } footer: {
                Text("Episodes you've already logged keep their own dates. Ones without a date count under Date Unknown in Watch Time.")
                    .foregroundStyle(Palette.secondaryText)
            }
            Section {
                ForEach(review.shows) { show in
                    ImportShowRow(show: show)
                }
            } header: {
                SectionTitle("Shows")
            }
            if !review.unmatched.isEmpty {
                notFound
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Metrics.spacingTiny) {
                AdaptiveGlassGroup {
                    GlassActionButton(
                        title: "Import ^[\(review.episodeCount) Episode](inflect: true)",
                        style: .prominent,
                        isBusy: isImporting,
                        action: onImport
                    )
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.save)
                }
                SecondaryTextButton(title: "Choose Another File", action: onChooseAnother)
                    .disabled(isImporting)
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.chooseAnother)
            }
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.bottom, Metrics.spacingSmall)
        }
    }

    private var notFound: some View {
        Section {
            ForEach(review.unmatched, id: \.self) { title in
                Label(title, systemImage: ImportViewConstants.Symbol.notFound)
                    .foregroundStyle(Palette.secondaryText)
            }
        } header: {
            SectionTitle("Not Found")
        } footer: {
            Text("TMDB has no match for these, so they're left out.")
                .foregroundStyle(Palette.secondaryText)
        }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.notFound)
    }
}

/// One show in the review: its poster, name, and how many episodes come in, and how many of those have no date.
private struct ImportShowRow: View {
    let show: ReviewedShow
    @ScaledMetric(relativeTo: .body) private var posterWidth = ImportViewConstants.rowPosterWidth

    var body: some View {
        HStack(spacing: Metrics.spacingMedium) {
            PosterImage(path: show.show.posterPath, size: .w92, compact: true)
                .frame(width: posterWidth)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(show.show.name)
                    .font(.body.weight(.semibold))
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.ImportHistory.show(show.id))
    }

    private var detail: LocalizedStringKey {
        let undated = show.undatedCount
        return undated == 0
            ? "^[\(show.episodes.count) episode](inflect: true)"
            : "^[\(show.episodes.count) episode](inflect: true), \(undated) without a date"
    }
}

#Preview {
    let imported = ImportedShowID(tmdb: nil, tvdb: nil, title: "Severance")
    let show = ReviewedShow(
        show: ShowRef(id: OfflineConstants.Watching.severance, name: "Severance", posterPath: nil),
        totalEpisodes: nil,
        episodes: [ImportedEpisode(show: imported, season: 1, episode: 1, watchedAt: nil, runtimeMinutes: nil)]
    )
    ImportReviewList(
        review: ImportReview(source: .tvTime, shows: [show], unmatched: ["Hometown Cha-Cha-Cha"]),
        isImporting: false,
        onImport: {},
        onChooseAnother: {}
    )
}
