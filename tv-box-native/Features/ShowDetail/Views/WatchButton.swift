import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Opens the show in the app of the service it streams on, wearing its logo, or only its logo beside a bigger button.
struct WatchButton: View {
    let model: ShowDetailModel
    var isGlyph = false
    let onChangeService: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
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

    /// The largest text needs its words, so the glyph gives way to a whole button.
    private var isRound: Bool { isGlyph && !typeSize.isAccessibilitySize }
    private var shape: ButtonBorderShape { isRound ? .circle : .capsule }

    @ViewBuilder private var offer: some View {
        switch model.watchOffer {
        case .loading:
            Button {} label: { label(Text("Watch"), logoPath: nil) }
                .watchStyle(isProminent: !isGlyph, shape: shape)
                .disabled(true)
                .placeholderBreathing()
                .accessibilityLabel(Text("Loading"))
        case let .service(name, logoPath, .missing):
            // No link to open, so it only says where; a tap picks another service.
            Button(action: onChangeService) { label(Text("On \(name)"), logoPath: logoPath) }
                .secondaryActionStyle(shape: shape)
                .accessibilityHint(Text("Changes where it streams."))
                .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        case let .service(name, logoPath, link):
            Button {
                if case let .ready(link) = link { openURL(link.playURL) } else { opensWhenReady = true }
            } label: {
                label(Text("Watch"), logoPath: logoPath, isOpening: opensWhenReady)
            }
            .watchStyle(isProminent: !isGlyph, shape: shape)
            .accessibilityLabel(Text("Watch on \(name)"))
            .accessibilityHint(Text("Opens the \(name) app."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.watchOn)
        case .nowhere:
            Button(action: onChangeService) {
                Label("Set Service", systemImage: ShowDetailViewConstants.Symbol.streaming)
                    .cardAction(isGlyph: isRound)
            }
            .secondaryActionStyle(shape: shape)
            .accessibilityHint(Text("It isn't streaming where you are."))
            .accessibilityIdentifier(AccessibilityID.ShowDetail.streaming)
        }
    }

    private func label(_ title: Text, logoPath: String?, isOpening: Bool = false) -> some View {
        Label { title } icon: {
            if isOpening {
                ProgressView()
                    .tint(isGlyph ? nil : Palette.prominentFillLabel)
            } else if let logoPath {
                ProviderLogo(
                    path: logoPath, size: ShowDetailViewConstants.watchLogoSize, cornerRadius: ShowDetailViewConstants.watchLogoCornerRadius
                )
            } else {
                Image(systemName: isGlyph ? ShowDetailViewConstants.Symbol.streaming : ShowDetailViewConstants.Symbol.play)
            }
        }
        .cardAction(isGlyph: isRound)
    }
}

private extension View {
    /// Watching leads the card, except beside Start Watching.
    @ViewBuilder
    func watchStyle(isProminent: Bool, shape: ButtonBorderShape) -> some View {
        if isProminent { prominentActionStyle() } else { secondaryActionStyle(shape: shape) }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    WatchButton(model: model) {}
        .controlSize(.large)
        .padding()
        .task { await model.load() }
}
