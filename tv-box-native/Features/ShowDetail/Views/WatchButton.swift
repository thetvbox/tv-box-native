import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Opens the show in the app of the service it streams on, wearing its logo; the page's menu changes the service.
struct WatchButton: View {
    let model: ShowDetailModel
    let onChangeService: () -> Void
    @Environment(\.openURL) private var openURL
    /// Tapped before the link arrived, so the app opens as soon as it does.
    @State private var opensWhenReady = false

    var body: some View {
        offer
            .motionSensitiveAnimation(.smooth, value: model.watchOffer)
            .onChange(of: model.watchOffer) { _, offer in
                guard opensWhenReady, !offer.isFindingLink else { return }
                opensWhenReady = false
                if let link = offer.link { openURL(link.playURL) }
            }
    }

    @ViewBuilder private var offer: some View {
        switch model.watchOffer {
        case .loading:
            Button {} label: { label(Text("Watch"), logoPath: nil) }
                .prominentActionStyle()
                .tint(Palette.prominentFill)
                .disabled(true)
                .placeholderBreathing()
                .accessibilityLabel(Text("Loading"))
        case let .service(name, logoPath, .missing):
            // No link to open, so it only says where; a tap picks another service.
            Button(action: onChangeService) { label(Text("On \(name)"), logoPath: logoPath) }
                .secondaryActionStyle()
                .accessibilityHint(Text("Changes where it streams."))
                .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        case let .service(name, logoPath, link):
            Button {
                if case let .ready(link) = link { openURL(link.playURL) } else { opensWhenReady = true }
            } label: {
                label(Text("Watch"), logoPath: logoPath, isOpening: opensWhenReady)
            }
            .prominentActionStyle()
            .tint(Palette.prominentFill)
            .accessibilityLabel(Text("Watch on \(name)"))
            .accessibilityHint(Text("Opens the \(name) app."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.watchOn)
        case .nowhere:
            Button(action: onChangeService) {
                Label("Set Service", systemImage: ShowDetailViewConstants.Symbol.streaming)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
            }
            .secondaryActionStyle()
            .accessibilityHint(Text("It isn't streaming where you are."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        }
    }

    private func label(_ title: Text, logoPath: String?, isOpening: Bool = false) -> some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if isOpening {
                ProgressView()
                    .tint(Palette.prominentFillLabel)
            } else if let logoPath {
                ProviderLogo(
                    path: logoPath, size: ShowDetailViewConstants.watchLogoSize, cornerRadius: ShowDetailViewConstants.watchLogoCornerRadius
                )
            } else {
                Image(systemName: ShowDetailViewConstants.Symbol.play)
            }
            title
        }
        .font(.subheadline.weight(.semibold))
        .frame(maxWidth: .infinity, minHeight: ShowDetailViewConstants.watchLogoSize)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    WatchButton(model: model) {}
        .controlSize(.large)
        .padding()
        .task { await model.load() }
}
