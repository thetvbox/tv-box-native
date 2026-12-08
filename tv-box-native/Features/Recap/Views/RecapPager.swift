import SwiftUI
import TVBoxRecap

/// The year's chapters as full-screen pages, a gentle tap as each one lands, reaching under the bars so every page's artwork
/// fills the screen: the opening on a wall of the year's posters, each page after on the glow of one of its top shows.
struct RecapPager: View {
    let recap: YearRecap
    let card: Image?
    @Binding var chapter: RecapChapter?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(recap.chapters.enumerated()), id: \.element) { index, chapter in
                        let height = proxy.size.height + insets.top + insets.bottom
                        RecapPage(backdrop: backdrop(for: index), height: height, insets: insets) { played in
                            RecapChapterView(chapter: chapter, recap: recap, card: card, played: played, startOver: startOver)
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier(AccessibilityID.Recap.page(chapter.id))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $chapter)
            .scrollTargetBehavior(RecapPaging(pages: !typeSize.isAccessibilitySize))
            .scrollIndicators(.hidden)
            // The glow runs up behind the bar's glass buttons rather than under a band that dims it.
            .scrollEdgeEffectHidden(true, for: .top)
            .ignoresSafeArea()
            .accessibilityIdentifier(AccessibilityID.Recap.screen)
        }
        .sensoryFeedback(.selection, trigger: chapter)
    }

    /// The poster wall for the opening, then the year's top shows in turn, so each page has its own glow.
    private func backdrop(for index: Int) -> RecapBackdrop.Style {
        guard index > 0 else { return .wall(wallPosters) }
        let shows = recap.topShows
        guard !shows.isEmpty else { return .glow(nil) }
        return .glow(shows[(index - 1) % shows.count].posterPath)
    }

    /// The year's most watched shows, then the rest it finished, each once.
    private var wallPosters: [String?] {
        var seen = Set<String>()
        let paths = recap.topShows.map(\.posterPath) + recap.finished.map(\.showPosterPath)
        return paths.compactMap { $0 }.filter { seen.insert($0).inserted }.map { Optional($0) }
    }

    private func startOver() {
        withAnimation(reduceMotion ? nil : .smooth) { chapter = .opening }
    }
}

#Preview {
    @Previewable @State var chapter: RecapChapter? = .opening
    NavigationStack {
        RecapPager(recap: PreviewSamples.yearRecap, card: nil, chapter: $chapter)
    }
}
