import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxImport

/// A show's seasons as their posters; tapping one says it's been seen, and holding one can say so for every season up to it.
struct SeasonPicker: View {
    let show: ReviewedShow
    let onChange: (Set<Int>) -> Void
    @WideScaledMetric(relativeTo: .caption) private var width = ImportViewConstants.seasonPosterWidth

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            header
            TileGrid(minimumWidth: width, spacing: Metrics.spacingSmall, rowSpacing: Metrics.spacingMedium) {
                ForEach(show.seasons) { tile($0) }
            }
            .motionSensitiveAnimation(.snappy, value: chosen)
        }
        .sensoryFeedback(.selection, trigger: chosen)
    }

    private var header: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall), accessible: VStackLayout(alignment: .leading)) {
            Text("How Much Have You Seen?")
                .textRole(.sectionTitle)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            let hasAll = show.seasons.allSatisfy { chosen.contains($0.number) }
            Button(hasAll ? "Clear" : "All of It") { onChange(hasAll ? [] : Set(show.seasons.map(\.number))) }
                .buttonStyle(.chip)
                .accessibilityIdentifier(AccessibilityID.ImportHistory.allSeasons)
        }
    }

    private func tile(_ season: ReviewedSeason) -> some View {
        let coming = show.episodeCount(inSeason: season.number)
        let isChosen = coming > 0
        return Button { onChange(chosen.symmetricDifference([season.number])) } label: {
            VStack(spacing: Metrics.spacingXSmall) {
                PosterImage(path: season.posterPath ?? show.show.posterPath, size: .w185)
                    .frame(maxWidth: ImportViewConstants.seasonWidestPoster)
                    .chosenMark(isChosen, in: .rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
                VStack(spacing: 0) {
                    Text("Season \(season.number)")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.primary)
                    count(of: season, coming: coming)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
                .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .contextMenu {
            Button("Seen Up to Season \(season.number)", systemImage: ImportViewConstants.Symbol.upToHere) {
                onChange(Set(show.seasons.map(\.number).filter { $0 <= season.number }))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.ImportHistory.season(season.number))
    }

    /// The season's episodes, or how many of them were read when it's only some.
    private func count(of season: ReviewedSeason, coming: Int) -> Text {
        coming > 0 && coming < season.episodeCount
            ? Text("\(coming) of \(season.episodeCount)") : Text("^[\(season.episodeCount) episode](inflect: true)")
    }

    private var chosen: Set<Int> {
        Set(show.seasons.map(\.number).filter { show.episodeCount(inSeason: $0) > 0 })
    }
}

/// A show's seasons on a sheet of their own, for one show among several.
struct SeasonPickerSheet: View {
    let model: ImportModel
    let showID: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                if let show = model.review?.show(showID) {
                    SeasonPicker(show: show) { seasons in Task { await model.setSeasons(seasons, of: show) } }
                        .padding(Metrics.spacingMedium)
                        .task { await model.prepareSeasons(of: show) }
                }
            }
            .fittingNavigationTitle(Text(verbatim: model.review?.show(showID)?.show.name ?? ""))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton { dismiss() }
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.seasonsDone)
                }
            }
            // Shown here because the page's own alert can't appear over this sheet.
            .errorAlert("Couldn't Load", message: model.problem, dismiss: model.dismissProblem)
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    let seasons = (1 ... 5).map { ReviewedSeason(number: $0, posterPath: nil, episodeCount: 10) }
    ScrollView {
        SeasonPicker(show: ReviewedShow(show: ShowRef(id: 1, name: "You", posterPath: nil), seasons: seasons, episodes: [])) { _ in }
            .padding()
    }
}
