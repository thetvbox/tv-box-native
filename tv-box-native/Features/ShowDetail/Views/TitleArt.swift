import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show's name as its own title art, or in words until there is some; art too close to the page's colour takes the text's.
struct TitleArt: View {
    let name: String
    let logo: TmdbLogo?
    @Environment(\.imagePipeline) private var pipeline
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var loaded: CGImage?

    var body: some View {
        Group {
            if let logo, let image = loaded ?? known, !typeSize.isAccessibilitySize {
                Image(decorative: image, scale: displayScale)
                    .renderingMode(blendsIn(image) ? .template : .original)
                    .resizable()
                    .foregroundStyle(Color.primary)
                    .frame(width: size(of: logo).width, height: size(of: logo).height)
                    .shadow(
                        color: Color(uiColor: .systemBackground).opacity(ShowDetailViewConstants.logoShadowOpacity),
                        radius: Metrics.spacingTiny
                    )
                    .transition(.opacity)
            } else {
                Text(name)
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
        .motionSensitiveAnimation(.easeOut, value: loaded != nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityAddTraits(.isHeader)
        .task(id: logo) {
            guard let url, let pipeline else { return }
            loaded = await pipeline.image(for: url, pixelSize: pixelSize)
        }
    }

    static func url(of logo: TmdbLogo) -> URL? {
        TmdbImage.url(logo.filePath, size: .w500)
    }

    static func pixelSize(at scale: CGFloat) -> Int {
        ImagePipeline.pixelSize(forPoints: ShowDetailViewConstants.logoWidth, scale: scale)
    }

    private var url: URL? { logo.flatMap(Self.url) }

    private var pixelSize: Int { Self.pixelSize(at: displayScale) }

    /// Art already in memory, so it's there from the page's first frame.
    private var known: CGImage? {
        url.flatMap { pipeline?.cachedImage(for: $0, pixelSize: pixelSize) }
    }

    /// As big as fits the hero without a wide logo looking tiny or a square one towering.
    private func size(of logo: TmdbLogo) -> CGSize {
        let ratio = CGFloat(logo.aspectRatio)
        let height = min(ShowDetailViewConstants.logoWidth / ratio, ShowDetailViewConstants.logoHeight)
        return CGSize(width: height * ratio, height: height)
    }

    private func blendsIn(_ image: CGImage) -> Bool {
        guard let lightness = ArtworkTone.lightness(of: image) else { return false }
        return colorScheme == .dark
            ? lightness < ShowDetailViewConstants.logoTooDark : lightness > ShowDetailViewConstants.logoTooLight
    }
}

#Preview {
    TitleArt(name: "Severance", logo: nil)
}
