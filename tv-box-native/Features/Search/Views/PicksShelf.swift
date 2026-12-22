import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Picks for You: wide cards of what's popular now that suits the member, each saying why, with Tune to change what's picked.
struct PicksShelf: View {
    let picks: PicksModel
    let zoom: Namespace.ID
    let library: UserLibrary
    let userID: UUID
    @WideScaledMetric(relativeTo: .headline) private var cardWidth = SearchViewConstants.pickWidth
    @State private var tuning = false
    @State private var position = ScrollPosition(edge: .leading)

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            heading
                .padding(.horizontal, Metrics.spacingMedium)
            if picks.phase == .loaded, picks.picks.isEmpty {
                Text("Nothing fits that right now. Tune it to let more in.")
                    .textRole(.rowDetail)
                    .padding(.horizontal, Metrics.spacingMedium)
            } else {
                shelf
            }
        }
        .motionSensitiveAnimation(Motion.entrance, value: picks.picks.map(\.id))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Search.picks)
        .errorAlert(message: picks.errorMessage, dismiss: picks.dismissError)
        .sheet(isPresented: $tuning) { PicksTuneSheet(picks: picks) }
    }

    /// The title and Tune side by side, over one line saying what the picks come from.
    private var heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeader(Text("Picks for You")) {
                Button("Tune", systemImage: SearchViewConstants.Symbol.tune) { tuning = true }
                    .buttonStyle(.chip(isSelected: !picks.tuning.isUntouched))
                    .accessibilityHint(Text("Changes what's picked for you."))
                    .accessibilityIdentifier(AccessibilityID.Search.tunePicks)
            }
            source
                .textRole(.meta)
                .contentTransition(.opacity)
        }
    }

    private var source: Text {
        let genres = picks.leanings
        guard !genres.isEmpty else { return Text("What's popular right now") }
        let named = genres.formatted(.list(type: .and))
        return switch picks.tuning.age {
        case .new: Text("New this year in \(named)")
        case .current: Text("Popular now in \(named)")
        case .any: Text("Old and new in \(named)")
        }
    }

    private var shelf: some View {
        Shelf {
            if picks.phase == .loaded {
                ForEach(Array(picks.picks.enumerated()), id: \.element.id) { index, pick in
                    card(pick)
                        .shelfEntrance(at: index)
                }
            } else {
                ForEach(0..<SearchViewConstants.pickPlaceholders, id: \.self) { _ in
                    PickCardPlaceholder()
                        .containerRelativeFrame(.horizontal) { room, _ in width(in: room) }
                }
                .placeholderBreathing()
                .transition(.opacity)
                .accessibilityHidden(true)
            }
        }
        .scrollPosition($position)
        // A new tuning starts again from its best pick.
        .onChange(of: picks.tuning) { position.scrollTo(edge: .leading) }
    }

    /// A card grows with the text but always leaves a peek of the next one.
    private func width(in room: CGFloat) -> CGFloat {
        min(cardWidth, room * SearchViewConstants.widestPickShare)
    }

    private func card(_ pick: Pick) -> some View {
        let source = SearchViewConstants.zoom(SearchViewConstants.picksSection, pick.id)
        return NavigationLink(value: ShowRoute(pick.show).zooming(from: source)) {
            PickCard(pick: pick, source: source, zoom: zoom)
                .containerRelativeFrame(.horizontal) { room, _ in width(in: room) }
        }
        .buttonStyle(.pressable)
        .contextMenu {
            SearchPosterMenu(show: pick.show, library: library, userID: userID)
            Section {
                Button("More Like This", systemImage: SearchViewConstants.Symbol.more) { Task { await picks.suggestMore(like: pick) } }
                Button("Less Like This", systemImage: SearchViewConstants.Symbol.less) { Task { await picks.suggestLess(like: pick) } }
                Button("Not Interested", systemImage: SearchViewConstants.Symbol.notInterested) {
                    Task { await picks.notInterested(pick) }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    @Previewable @Namespace var zoom
    NavigationStack {
        ScrollView {
            PicksShelf(picks: picks, zoom: zoom, library: PreviewSamples.library, userID: PreviewSamples.user.id)
        }
    }
    .task { await PreviewSamples.fill(picks, from: search) }
}
