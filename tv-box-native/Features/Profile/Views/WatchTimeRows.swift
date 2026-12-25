import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// What else takes as long as the hours watched, a different thing with each tap.
struct WatchTimeComparisonRow: View {
    let minutes: Int
    let onShuffle: () -> Void
    @State private var index = 0

    var body: some View {
        let comparisons = WatchTimeComparison.fitting(minutes)
        if !comparisons.isEmpty {
            let comparison = comparisons[index % comparisons.count]
            Button {
                index += 1
                onShuffle()
            } label: {
                AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                    Image(systemName: comparison.kind.symbol)
                        .font(.title3.weight(.semibold))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minWidth: ProfileViewConstants.WatchTime.rowArtWidth)
                    comparison.text
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentTransition(.opacity)
                    if comparisons.count > 1 {
                        Image(systemName: ProfileViewConstants.Symbol.shuffle)
                            .font(.footnote.weight(.bold))
                            .symbolEffect(.bounce, value: index)
                    }
                }
                .watchTimeRow()
            }
            .buttonStyle(.pressable)
            .sensoryFeedback(.selection, trigger: index)
            .motionSensitiveAnimation(.snappy, value: index)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(comparison.text)
            .accessibilityHint(Text("Shows another comparison."))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(AccessibilityID.Profile.watchTimeComparison)
        }
    }
}

/// The show most of the time went to, opening its page.
struct MostWatchedRow: View {
    let top: MostWatchedShow
    let owner: ProfileOwner

    var body: some View {
        NavigationLink(value: owner.route(for: ShowRoute(id: top.show.id, name: top.show.name, posterPath: top.show.posterPath))) {
            AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingSmall)) {
                PosterImage(path: top.show.posterPath, size: .w154, compact: true)
                    .frame(width: ProfileViewConstants.WatchTime.rowArtWidth)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Most Watched")
                        .font(TextRole.eyebrow.font)
                        .textCase(.uppercase)
                    Text(verbatim: top.show.name)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                    Text("^[\(top.hours) hour](inflect: true)")
                        .font(.footnote)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: ProfileViewConstants.Symbol.disclosure)
                    .font(.caption.weight(.bold))
            }
            .watchTimeRow()
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Most watched, \(top.show.name), ^[\(top.hours) hour](inflect: true)"))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.Profile.watchTimeTopShow)
    }
}

private extension View {
    /// A darker pane on the card, so white text keeps its contrast wherever the light behind it moves.
    func watchTimeRow() -> some View {
        padding(Metrics.spacingSmall)
            .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget, alignment: .leading)
            .background(
                .black.opacity(ProfileViewConstants.WatchTime.rowShade),
                in: .rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous)
            )
            .contentShape(.rect)
    }
}

#Preview {
    let show = ShowRef(id: 1, name: "Severance", posterPath: nil)
    NavigationStack {
        VStack {
            WatchTimeComparisonRow(minutes: 7_920) {}
            MostWatchedRow(top: MostWatchedShow(show: show, minutes: 900), owner: PreviewSamples.owner)
        }
        .foregroundStyle(.white)
        .padding()
        .background(.indigo)
    }
}
