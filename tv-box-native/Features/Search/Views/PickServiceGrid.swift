import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The region's streaming services as their app icons; the chosen ones get a ring and a check, and the rest step back.
struct PickServiceGrid: View {
    let picks: PicksModel
    @ScaledMetric(relativeTo: .caption) private var width = SearchViewConstants.tuneServiceWidth

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: width), alignment: .top)], spacing: Metrics.spacingMedium) {
            ForEach(picks.streamingServices, id: \.providerID) { service in
                tile(service)
            }
        }
        .padding(.vertical, Metrics.spacingXSmall)
    }

    private func tile(_ service: TmdbProviderListItem) -> some View {
        let isChosen = picks.tuning.services.contains(service.providerName)
        let name = ServiceName.short(service.providerName)
        return Button { Task { await picks.toggle(service: service.providerName) } } label: {
            VStack(spacing: Metrics.spacingXSmall) {
                ProviderLogo(
                    path: service.logoPath,
                    size: SearchViewConstants.tuneServiceLogoSize,
                    cornerRadius: SearchViewConstants.serviceLogoCorner
                )
                .opacity(isChosen || picks.tuning.services.isEmpty ? 1 : SearchViewConstants.unchosenOpacity)
                .overlay { if isChosen { ring } }
                .overlay(alignment: .bottomTrailing) { if isChosen { check } }
                Text(name)
                    .font(.caption.weight(.medium))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text(name))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.Search.tuneService(service.providerID))
    }

    private var ring: some View {
        RoundedRectangle(cornerRadius: SearchViewConstants.serviceLogoCorner, style: .continuous)
            .strokeBorder(Palette.prominentFill, lineWidth: SearchViewConstants.chosenRingWidth)
            .transition(.opacity)
    }

    private var check: some View {
        Image(systemName: SearchViewConstants.Symbol.chosen)
            .font(.title3)
            .symbolRenderingMode(.palette)
            .foregroundStyle(Palette.prominentFillLabel, Palette.prominentFill)
            .offset(x: Metrics.spacingBullet, y: Metrics.spacingBullet)
            .transition(.scale.combined(with: .opacity))
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    Form { PickServiceGrid(picks: picks) }
        .task { await PreviewSamples.fill(picks, from: search) }
}
