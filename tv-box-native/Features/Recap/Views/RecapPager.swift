import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxRecap

/// The year's chapters as full-screen pages under the bars, a gentle tap as each lands: a wall of posters, then a glow per page.
struct RecapPager: View {
    let recap: YearRecap
    let card: Image?
    @Binding var chapter: RecapChapter?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            ScrollViewReader { reader in
                ScrollView {
                    // A plain stack of its dozen pages: on iOS 26 a lazy one kept re-measuring pages it paged past and never settled.
                    VStack(spacing: 0) {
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
                .hidesScrollEdgeEffect(for: .top)
                .ignoresSafeArea()
                .accessibilityIdentifier(AccessibilityID.Recap.screen)
                // Pages change height with the text size, so the open one is lined back up rather than left part-scrolled.
                .onChange(of: typeSize) {
                    if let chapter { reader.scrollTo(chapter, anchor: .top) }
                }
            }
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

    /// The year's most watched shows, then the rest it finished, each once, repeated to fill the wall when the year was short.
    private var wallPosters: [String?] {
        var seen = Set<String>()
        let paths = recap.topShows.map(\.posterPath) + recap.finished.map(\.showPosterPath)
        let unique = paths.compactMap { $0 }.filter { seen.insert($0).inserted }
        return (0..<RecapViewConstants.wallPosters).map { unique.isEmpty ? nil : unique[$0 % unique.count] }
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
