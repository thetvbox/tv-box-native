import SwiftUI
import TVBoxDesignSystem

/// A streaming service to choose, with how many shows it would leave where that's known.
struct ServiceOption: Identifiable, Equatable {
    /// What it's chosen by.
    let id: String
    let name: String
    let logoPath: String?
    var matches: Int?
}

/// Streaming services as their app icons; the chosen ones get a ring and a check, and the rest step back.
struct ServiceGrid: View {
    let services: [ServiceOption]
    let chosen: Set<String>
    /// Whether the ones not chosen step back, as they do where several can be.
    var fadesOthers = true
    let toggle: (ServiceOption) -> Void
    @ScaledMetric(relativeTo: .caption) private var width = ShowsViewConstants.serviceTileWidth

    var body: some View {
        // Every tile at once, not lazily, since a form's row holds the grid.
        TileGrid(minimumWidth: width, spacing: Metrics.spacingXSmall, rowSpacing: Metrics.spacingMedium) {
            ForEach(services) { tile($0) }
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .motionSensitiveAnimation(.snappy, value: chosen)
    }

    private func tile(_ service: ServiceOption) -> some View {
        let isChosen = chosen.contains(service.id)
        // One that would leave nothing can't be chosen, but one already chosen can always be let go.
        let isEmpty = service.matches == 0 && !isChosen
        return Button { toggle(service) } label: {
            VStack(spacing: Metrics.spacingXSmall) {
                ProviderLogo(
                    path: service.logoPath, size: ShowsViewConstants.serviceLogoSize, cornerRadius: ShowsViewConstants.serviceLogoCorner
                )
                .opacity(isEmpty || (fadesOthers && !isChosen && !chosen.isEmpty) ? ShowsViewConstants.unchosenOpacity : 1)
                .chosenMark(isChosen, in: .rect(cornerRadius: ShowsViewConstants.serviceLogoCorner, style: .continuous))
                VStack(spacing: 0) {
                    Text(service.name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.primary)
                        // One word shrinks a little on a small iPhone, rather than leaving Paramount's "+" on a line of its own.
                        .lineLimit(service.name.contains(" ") ? nil : 1)
                        .minimumScaleFactor(ShowsViewConstants.serviceNameScale)
                    if let matches = service.matches {
                        Text("^[\(matches) show](inflect: true)")
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.pressable)
        .disabled(isEmpty)
        .accessibilityLabel(service.matches.map { Text("\(service.name), ^[\($0) show](inflect: true)") } ?? Text(service.name))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityID.Choice.service(service.name))
    }
}

/// A section's services to choose from: the ones most people have, then the rest on request.
struct ServiceChoices: View {
    let services: [ServiceOption]
    let chosen: Set<String>
    let toggle: (ServiceOption) -> Void
    @State private var showsEvery = false

    var body: some View {
        ServiceGrid(services: showsEvery ? services : main, chosen: chosen, toggle: toggle)
        if !showsEvery, main.count < services.count {
            ShowAllButton("All Services") { showsEvery = true }
                .accessibilityIdentifier(AccessibilityID.Choice.allServices)
        }
    }

    /// The first two rows, and any chosen past them.
    private var main: [ServiceOption] {
        services.prefix(ShowsViewConstants.mainServices)
            + services.dropFirst(ShowsViewConstants.mainServices).filter { chosen.contains($0.id) }
    }
}

/// A row at the foot of a section that shows the rest of it in place.
struct ShowAllButton: View {
    private let title: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button { withAnimation(.snappy, action) } label: {
            HStack {
                Text(title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: ShowsViewConstants.Symbol.expand)
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
        }
    }
}

#Preview {
    @Previewable @State var chosen: Set = ["Hulu"]
    Form {
        ServiceGrid(
            services: ["Netflix", "Hulu", "Apple TV"].map { ServiceOption(id: $0, name: $0, logoPath: nil, matches: $0.count) },
            chosen: chosen
        ) { chosen.formSymmetricDifference([$0.id]) }
    }
}
