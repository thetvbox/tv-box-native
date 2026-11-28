import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Where the show streams in the member's region, whether the group set it by hand, and a way to correct it, stacked at the largest sizes.
struct StreamingRow: View {
    let model: ShowDetailModel
    let onChange: () -> Void

    var body: some View {
        AdaptiveStack {
            ProviderLogo(path: model.provider?.logoPath)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                if let provider = model.provider {
                    Text("Streaming on \(provider.name)")
                        .textRole(.rowTitle)
                } else {
                    Text("Not streaming where you are")
                        .textRole(.rowTitle)
                }
                if model.streamingOverride != nil {
                    Label("Set by your group", systemImage: ShowDetailViewConstants.Symbol.group)
                        .textRole(.meta)
                } else {
                    Text("Data from JustWatch")
                        .textRole(.meta)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(model.provider == nil ? "Set" : "Change", action: onChange)
                .buttonStyle(.chip)
                .accessibilityLabel(model.provider == nil ? Text("Set Streaming Service") : Text("Change Streaming Service"))
                .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        }
    }
}

/// Opens the show in its streaming app, which picks up where the member left off, like Play in the TV app.
struct WatchOnButton: View {
    let link: WatchLink
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            openURL(link.playURL)
        } label: {
            Label("Watch on \(link.name)", systemImage: ShowDetailViewConstants.Symbol.play)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.prominentFillLabel)
                .frame(maxWidth: .infinity, minHeight: Metrics.controlHeight)
        }
        .buttonStyle(.glassProminent)
        .tint(Palette.prominentFill)
        .accessibilityHint(Text("Opens the \(link.name) app."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.watchOn)
    }
}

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
    @Previewable @State var model = PreviewSamples.showDetail()
    List { StreamingRow(model: model) {} }
    .task { await model.load() }
}

#Preview("Logo placeholder") {
    ProviderLogo(path: nil)
}
