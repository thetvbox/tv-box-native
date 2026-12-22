import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Shows as a row of small posters over a line about them, moving into place as what's under it changes which shows they are.
struct PosterStrip<Caption: View>: View {
    let shows: [ShowRef]
    /// True while the shows are on their way, when stand-ins hold the row.
    var isLoading = false
    @ViewBuilder let caption: Caption
    @State private var position = ScrollPosition(edge: .leading)

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            posters
            caption
                .padding(.horizontal, Metrics.spacingMedium)
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .frame(maxWidth: .infinity, alignment: .leading)
        .motionSensitiveAnimation(.bouncy, value: shows.map(\.id))
        // A change starts again from its first show.
        .onChange(of: shows.map(\.id)) { position.scrollTo(edge: .leading) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Choice.preview)
    }

    private var posters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Metrics.spacingXSmall) {
                if shows.isEmpty {
                    ForEach(0..<ShowsViewConstants.stripPlaceholders, id: \.self) { _ in
                        PosterImage(path: nil, compact: true)
                            .frame(width: ShowsViewConstants.stripPosterWidth)
                            .opacity(isLoading ? 1 : ShowsViewConstants.unchosenOpacity)
                    }
                } else {
                    ForEach(shows, id: \.id) { show in
                        PosterImage(path: show.posterPath, size: .w154, compact: true)
                            .frame(width: ShowsViewConstants.stripPosterWidth)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text(show.name))
                            .transition(.scale(scale: ShowsViewConstants.stripPosterScale).combined(with: .opacity))
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Metrics.spacingMedium, for: .scrollContent)
        .scrollPosition($position)
    }
}

/// A form of choices under a poster strip that stays in view, so each choice shows what it does; it scrolls away where room is short.
struct PreviewedForm<Preview: View, Content: View>: View {
    @ViewBuilder let preview: Preview
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var height

    var body: some View {
        Form {
            if !keepsPreviewInView {
                preview
                    .listRowInsets(EdgeInsets())
            }
            content
        }
        .adaptiveTopBar { if keepsPreviewInView { preview } }
        .keepsNavigationBarOnScroll()
    }

    /// Large text and a phone on its side leave too little room under a fixed row of posters.
    private var keepsPreviewInView: Bool {
        !typeSize.isAccessibilitySize && height != .compact
    }
}

#Preview {
    NavigationStack {
        PreviewedForm {
            PosterStrip(shows: []) { Text(verbatim: "0 Shows").textRole(.meta) }
        } content: {
            Toggle(String("Drama"), isOn: .constant(true))
        }
    }
}
