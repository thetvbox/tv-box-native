import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Where the show streams in your region as one card: tap it to open the service's app right where you left off.
struct StreamingRow: View {
    let model: ShowDetailModel
    let onChange: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            if let link = model.watchLink {
                Button { openURL(link.playURL) } label: { card(link: link) }
                    .buttonStyle(.pressable)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Watch on \(link.name)"))
                    .accessibilityHint(Text("Opens the \(link.name) app."))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.watchOn)
            } else {
                card(link: nil)
                    .accessibilityElement(children: .combine)
            }
            footer
        }
    }

    private func card(link: WatchLink?) -> some View {
        AdaptiveStack {
            ProviderLogo(
                path: model.provider?.logoPath,
                size: ShowDetailViewConstants.watchLogoSize,
                cornerRadius: ShowDetailViewConstants.watchLogoCornerRadius
            )
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title(link: link)
                    .textRole(.rowTitle)
                subtitle(link: link)
                    .textRole(.rowDetail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if link != nil {
                Image(systemName: ShowDetailViewConstants.Symbol.play)
                    .font(.body.weight(.bold))
                    .foregroundStyle(Palette.prominentFillLabel)
                    .frame(width: ShowDetailViewConstants.nextMarkSize, height: ShowDetailViewConstants.nextMarkSize)
                    .background(Palette.prominentFill, in: .circle)
            }
        }
        .padding(Metrics.spacingSmall)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
    }

    private func title(link: WatchLink?) -> Text {
        if let link { return Text("Watch on \(link.name)") }
        if let provider = model.provider { return Text("Streaming on \(ServiceName.display(provider.name))") }
        return Text("Not streaming where you are")
    }

    private func subtitle(link: WatchLink?) -> Text {
        if let link { return Text("Opens the \(link.name) app") }
        if model.provider != nil { return Text("No link to the app yet") }
        return Text("Set a service if you watch it somewhere")
    }

    /// Where the answer came from, and the way to correct it, kept small under the card.
    private var footer: some View {
        HStack(alignment: .firstTextBaseline) {
            if model.streamingOverride != nil {
                Label("Set by your group", systemImage: ShowDetailViewConstants.Symbol.group)
            } else {
                Text("Data from JustWatch")
            }
            Spacer(minLength: Metrics.spacingXSmall)
            Button(model.provider == nil ? "Set Service" : "Change Service", action: onChange)
                .font(.footnote.weight(.semibold))
                .buttonStyle(.borderless)
                .frame(minHeight: Metrics.minimumTapTarget)
                .contentShape(.rect)
                .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        }
        .textRole(.meta)
        .padding(.horizontal, Metrics.spacingXSmall)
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
