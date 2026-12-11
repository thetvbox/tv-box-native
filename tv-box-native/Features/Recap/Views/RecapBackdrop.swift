import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Near-black lit by the year's artwork, as Music lights a song: one poster blurred to a glow, or a wall of posters to open.
struct RecapBackdrop: View {
    enum Style {
        /// One poster, blurred into a glow behind the page.
        case glow(String?)
        /// The year's posters as a tilted wall across the top, fading into black.
        case wall([String?])
    }

    let style: Style
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack(alignment: .top) {
            RecapViewConstants.ink
            // At the largest text sizes the words fill the page, so the artwork steps back rather than sit behind them.
            if !typeSize.isAccessibilitySize {
                artwork
            }
            RecapViewConstants.ink.opacity(RecapViewConstants.veilOpacity)
            LinearGradient(colors: [.clear, RecapViewConstants.ink], startPoint: .top, endPoint: .bottom)
                .opacity(RecapViewConstants.fadeOpacity)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    @ViewBuilder private var artwork: some View {
        switch style {
        case .glow(let path):
            // With no poster there is nothing to load and the page stays plain near-black.
            RemoteImage(url: TmdbImage.poster(path, size: .w185)) { Color.clear }
                .blur(radius: RecapViewConstants.glowBlur)
                .opacity(RecapViewConstants.glowOpacity)
                .saturation(RecapViewConstants.glowSaturation)
                .frame(maxHeight: .infinity, alignment: .top)
                .clipped()
        case .wall(let paths):
            wall(paths)
        }
    }

    private func wall(_ paths: [String?]) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.spacingSmall), count: RecapViewConstants.wallColumns)
        return LazyVGrid(columns: columns, spacing: Metrics.spacingSmall) {
            ForEach(Array(paths.prefix(RecapViewConstants.wallPosters).enumerated()), id: \.offset) { _, path in
                // A poster that can't load is a plain dim tile, not a placeholder icon, so the wall stays a wall of artwork.
                Palette.quietFill
                    .aspectRatio(ShowsViewConstants.posterAspectRatio, contentMode: .fit)
                    .overlay { RemoteImage(url: TmdbImage.poster(path, size: .w185)) { Color.clear } }
                    .clipShape(.rect(cornerRadius: ShowsViewConstants.posterCornerRadius, style: .continuous))
            }
        }
        .padding(.horizontal, -Metrics.spacingExtraLarge)
        .rotationEffect(.degrees(RecapViewConstants.wallTilt))
        .scaleEffect(RecapViewConstants.wallScale, anchor: .top)
        .opacity(RecapViewConstants.wallOpacity)
        .mask {
            LinearGradient(
                stops: [.init(color: .black, location: 0), .init(color: .clear, location: RecapViewConstants.wallFade)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

#Preview {
    RecapBackdrop(style: .wall(Array(repeating: nil, count: RecapViewConstants.wallPosters)))
}
