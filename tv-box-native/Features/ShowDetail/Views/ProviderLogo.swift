import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A streaming service's square logo, or a TV glyph when there is none.
struct ProviderLogo: View {
    let path: String?
    var size = ShowDetailViewConstants.logoSize
    var cornerRadius = ShowDetailViewConstants.logoCornerRadius

    var body: some View {
        Palette.quietFill
            .frame(width: size, height: size)
            .overlay {
                RemoteImage(url: TmdbImage.providerLogo(path)) {
                    Image(systemName: ShowDetailViewConstants.Symbol.streaming)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

#Preview {
    ProviderLogo(path: nil)
}
