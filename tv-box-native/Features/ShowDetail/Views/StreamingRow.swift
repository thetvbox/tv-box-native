import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// Where the show streams in your region as one card: tap it to open the service's app right where you left off.
struct StreamingRow: View {
    let model: ShowDetailModel
    let onChange: () -> Void
    @Environment(\.openURL) private var openURL
    /// Tapped before the link arrived, so the app opens as soon as it does.
    @State private var opensWhenReady = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            offer
                .transition(.opacity)
            footer
        }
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
            card(logoPath: nil, title: Text(ShowDetailViewConstants.placeholderService), detail: Text("Opens the app"), mark: .play)
                .redacted(reason: .placeholder)
                .placeholderBreathing()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Loading"))
        case let .service(name, logoPath, .missing):
            card(
                logoPath: logoPath, title: Text("Watch on \(name)"), detail: Text("Search for it in the \(name) app"), mark: .none
            )
            .accessibilityElement(children: .combine)
        case let .service(name, logoPath, link):
            Button {
                if case let .ready(link) = link { openURL(link.playURL) } else { opensWhenReady = true }
            } label: {
                card(
                    logoPath: logoPath, title: Text("Watch on \(name)"), detail: Text("Opens the \(name) app"),
                    mark: opensWhenReady ? .opening : .play
                )
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Watch on \(name)"))
            .accessibilityHint(Text("Opens the \(name) app."))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.watchOn)
        case .nowhere:
            card(
                logoPath: nil, title: Text("Not streaming where you are"), detail: Text("Set a service if you watch it somewhere"),
                mark: .none
            )
            .accessibilityElement(children: .combine)
        }
    }

    private func card(logoPath: String?, title: Text, detail: Text, mark: Mark) -> some View {
        AdaptiveStack {
            ProviderLogo(
                path: logoPath,
                size: ShowDetailViewConstants.watchLogoSize,
                cornerRadius: ShowDetailViewConstants.watchLogoCornerRadius
            )
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                title
                    .textRole(.rowTitle)
                detail
                    .textRole(.rowDetail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if mark != .none { play(mark) }
        }
        .padding(Metrics.spacingSmall)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: ShowDetailViewConstants.nextCardCornerRadius, style: .continuous))
    }

    /// The round play mark, turning into a spinner while a tap waits for the link.
    private func play(_ mark: Mark) -> some View {
        Group {
            if mark == .opening {
                ProgressView()
                    .tint(Palette.prominentFillLabel)
            } else {
                Image(systemName: ShowDetailViewConstants.Symbol.play)
                    .font(.body.weight(.bold))
                    .foregroundStyle(Palette.prominentFillLabel)
            }
        }
        .frame(width: ShowDetailViewConstants.nextMarkSize, height: ShowDetailViewConstants.nextMarkSize)
        .background(Palette.prominentFill, in: .circle)
    }

    /// Whether the group chose the service, and the way to correct it, kept small under the card; sources live in Credits.
    private var footer: some View {
        HStack(alignment: .firstTextBaseline) {
            if model.streamingOverride != nil {
                Label("Set by your group", systemImage: ShowDetailViewConstants.Symbol.group)
            }
            Spacer(minLength: Metrics.spacingXSmall)
            Button(model.watchOffer == .nowhere ? "Set Service" : "Change Service", action: onChange)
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

/// What the card's trailing edge shows.
private enum Mark {
    case play, opening, none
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
