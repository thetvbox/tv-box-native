import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// A streaming service's logo as a small rounded tile with a hairline edge, for the corner of a poster or a card.
struct ProviderBadge: View {
    let provider: ResolvedProvider
    var size = ShowsViewConstants.badgeSize

    var body: some View {
        Palette.quietFill
            .overlay { RemoteImage(url: TmdbImage.providerLogo(provider.logoPath)) }
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * ShowsViewConstants.badgeCornerRatio, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: size * ShowsViewConstants.badgeCornerRatio, style: .continuous)
                    .strokeBorder(.white.opacity(ShowsViewConstants.badgeEdgeOpacity), lineWidth: 1)
            }
            .shadow(color: .black.opacity(ShowsViewConstants.badgeShadowOpacity), radius: ShowsViewConstants.badgeShadowRadius)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Streaming on \(ServiceName.display(provider.name))"))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    VStack {
        if let provider = model.provider {
            ProviderBadge(provider: provider)
            ProviderBadge(provider: provider, size: ShowsViewConstants.badgeSize * ShowsViewConstants.posterHeightUnits)
        }
    }
    .task { await model.load() }
}
