import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// What sits behind a Year in Review page: near-black, lit by the year's own artwork the way the Music app lights a song
/// with its cover, either one poster blurred into a soft glow or, on the opening page, a tilted wall of the year's posters.
struct RecapBackdrop: View {
    enum Style {
        /// One poster, blurred into a glow behind the page.
        case glow(String?)
        /// The year's posters as a tilted wall across the top, fading into black.
        case wall([String?])
    }

    let style: Style

    var body: some View {
        ZStack(alignment: .top) {
            RecapViewConstants.ink
            switch style {
            case .glow(let path):
                if let path {
                    RemoteImage(url: TmdbImage.poster(path, size: .w185))
                        .blur(radius: RecapViewConstants.glowBlur)
                        .opacity(RecapViewConstants.glowOpacity)
                        .saturation(RecapViewConstants.glowSaturation)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .clipped()
                }
            case .wall(let paths):
                wall(paths)
            }
            RecapViewConstants.ink.opacity(RecapViewConstants.veilOpacity)
            LinearGradient(colors: [.clear, RecapViewConstants.ink], startPoint: .top, endPoint: .bottom)
                .opacity(RecapViewConstants.fadeOpacity)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func wall(_ paths: [String?]) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.spacingSmall), count: RecapViewConstants.wallColumns)
        return LazyVGrid(columns: columns, spacing: Metrics.spacingSmall) {
            ForEach(Array(paths.prefix(RecapViewConstants.wallPosters).enumerated()), id: \.offset) { _, path in
                PosterImage(path: path, size: .w185)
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
