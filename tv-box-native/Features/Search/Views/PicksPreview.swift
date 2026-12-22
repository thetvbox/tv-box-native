import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// One line saying what the picks come from, such as "Popular now in Crime and Drama".
struct PicksSummary: View {
    let picks: PicksModel

    var body: some View {
        line
            .textRole(.meta)
            .contentTransition(.opacity)
    }

    private var line: Text {
        let genres = picks.leanings
        guard !genres.isEmpty else { return Text("What's popular right now") }
        let named = genres.formatted(.list(type: .and))
        return switch picks.tuning.age {
        case .new: Text("New this year in \(named)")
        case .current: Text("Popular now in \(named)")
        case .any: Text("Old and new in \(named)")
        }
    }
}

/// The picks as a row of small posters at the top of Tune Picks, moving into their new order as each change lands.
struct PicksPreview: View {
    let picks: PicksModel
    @State private var position = ScrollPosition(edge: .leading)

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            posters
            Group {
                if isEmpty {
                    Text("Nothing fits that right now. Let more in below.")
                        .textRole(.meta)
                } else {
                    PicksSummary(picks: picks)
                }
            }
            .padding(.horizontal, Metrics.spacingMedium)
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .frame(maxWidth: .infinity, alignment: .leading)
        .motionSensitiveAnimation(.bouncy, value: picks.picks.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Search.picksPreview)
    }

    private var isEmpty: Bool { picks.phase == .loaded && picks.picks.isEmpty }

    private var posters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.spacingXSmall) {
                if picks.phase == .loaded, !isEmpty {
                    ForEach(picks.picks) { pick in
                        PosterImage(path: pick.show.posterPath, size: .w154, compact: true)
                            .frame(width: SearchViewConstants.previewPosterWidth)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(pick.show.name))
                            .transition(.scale(scale: SearchViewConstants.previewPosterScale).combined(with: .opacity))
                    }
                } else {
                    ForEach(0..<SearchViewConstants.previewPlaceholders, id: \.self) { _ in
                        PosterImage(path: nil, compact: true)
                            .frame(width: SearchViewConstants.previewPosterWidth)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        .scrollPosition($position)
        // A change starts again from its best pick.
        .onChange(of: picks.tuning) { position.scrollTo(edge: .leading) }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    PicksPreview(picks: picks)
        .task { await PreviewSamples.fill(picks, from: search) }
}
