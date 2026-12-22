import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// One genre in Tune Picks: a bar for how much it counts, and a thumb up and a thumb down that move it.
struct PickGenreRow: View {
    let genre: TmdbGenre
    let picks: PicksModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .callout) private var symbolWidth = SearchViewConstants.genreSymbolWidth

    var body: some View {
        AdaptiveStack {
            HStack(spacing: Metrics.spacingSmall) {
                // The largest text needs the whole width for the name.
                if !typeSize.isAccessibilitySize {
                    Image(systemName: GenreSymbol.name(for: genre))
                        .font(.callout)
                        .foregroundStyle(Palette.accent)
                        .frame(width: symbolWidth)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: Metrics.spacingBullet) {
                    Text(genre.name)
                        .textRole(.rowTitle)
                    ProgressCapsule(fraction: picks.share(of: genre), fill: Palette.accent, track: Palette.controlFill)
                        .frame(height: SearchViewConstants.genreBarHeight)
                }
            }
            HStack(spacing: typeSize.isAccessibilitySize ? Metrics.spacingSmall : 0) {
                VoteButton(genre: genre, vote: .less, level: level) { ask(.less) }
                VoteButton(genre: genre, vote: .more, level: level) { ask(.more) }
            }
        }
        .listRowInsets(SearchViewConstants.genreRowInsets)
        .motionSensitiveAnimation(.bouncy, value: level)
    }

    private var level: PicksTuning.Level { picks.tuning.level(of: genre.id) }

    private func ask(_ level: PicksTuning.Level) {
        Task { await picks.ask(for: level, of: genre) }
    }
}

/// A round thumb that fills in while it's on: the accent for more, a plain contrasting fill for less.
private struct VoteButton: View {
    let genre: TmdbGenre
    let vote: PicksTuning.Level
    let level: PicksTuning.Level
    let action: () -> Void
    @ScaledMetric(relativeTo: .subheadline) private var size = SearchViewConstants.voteSize

    var body: some View {
        Button(action: action) {
            Image(systemName: isMore ? SearchViewConstants.Symbol.moreGenre : SearchViewConstants.Symbol.lessGenre)
                .symbolVariant(isOn ? .fill : .none)
                .symbolEffect(.bounce, value: isOn)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isOn ? label : Color.primary)
                .frame(width: size, height: size)
                .background(isOn ? fill : Palette.controlFill, in: .circle)
                .frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(isMore ? Text("More \(genre.name)") : Text("Less \(genre.name)"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(isMore ? AccessibilityID.Search.moreOf(genre.id) : AccessibilityID.Search.lessOf(genre.id))
    }

    private var isMore: Bool { vote == .more }
    private var isOn: Bool { vote == level }
    private var fill: Color { isMore ? Palette.prominentFill : Palette.secondaryFill }
    private var label: Color { isMore ? Palette.prominentFillLabel : Palette.secondaryFillLabel }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    Form {
        ForEach(picks.mainGenres, id: \.id) { PickGenreRow(genre: $0, picks: picks) }
    }
    .task { await PreviewSamples.fill(picks, from: search) }
}
