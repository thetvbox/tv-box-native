import SwiftUI
import TVBoxRecap

/// The year's chapters as full-screen pages, a gentle tap as each one lands, reaching under the bars so every glow fills the screen.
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
                        RecapPage(palette: index, height: proxy.size.height + insets.top + insets.bottom, insets: insets) { played in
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
