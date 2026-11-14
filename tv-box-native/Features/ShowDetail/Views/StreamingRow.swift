import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Where the show streams in the member's region, whether the group set it by hand, and a way to correct it.
struct StreamingRow: View {
    let model: ShowDetailModel
    let onChange: () -> Void

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            ProviderLogo(path: model.provider?.logoPath)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                if let provider = model.provider {
                    Text("Streaming on \(provider.name)")
                        .font(.body.weight(.semibold))
                } else {
                    Text("Not streaming where you are")
                        .font(.body.weight(.semibold))
                }
                if model.streamingOverride != nil {
                    Label("Set by your group", systemImage: ShowDetailViewConstants.Symbol.group)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(model.provider == nil ? "Set" : "Change", action: onChange)
                .buttonStyle(.glass)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        }
    }
}

/// A streaming service's square logo, or a TV glyph when there is none.
struct ProviderLogo: View {
    let path: String?

    var body: some View {
        Palette.secondaryFill
            .frame(width: ShowDetailViewConstants.logoSize, height: ShowDetailViewConstants.logoSize)
            .overlay {
                RemoteImage(url: TmdbImage.providerLogo(path)) {
                    Image(systemName: ShowDetailViewConstants.Symbol.streaming)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .clipShape(.rect(cornerRadius: ShowDetailViewConstants.logoCornerRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var model = ShowDetailModel(
        showID: OfflineConstants.Watching.severance,
        user: AppUser.sample(),
        library: AppEnvironment(mode: .uiTest(.watching)).data.members.library(for: AppUser.sample().id),
        services: AppEnvironment(mode: .uiTest(.watching)).data.showDetail
    )
    List { StreamingRow(model: model) {} }
    .task { await model.load() }
}

#Preview("Logo placeholder") {
    ProviderLogo(path: nil)
}
