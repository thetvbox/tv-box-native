import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// The show the camera found, rising from the bottom with its real poster, and the others it could be.
struct FoundShowCard: View {
    let shows: [ShowRef]
    let onOpen: (ShowRef) -> Void
    let onKeepLooking: () -> Void

    var body: some View {
        CameraCard {
            if let show = shows.first {
                AdaptiveStack(regular: HStackLayout(alignment: .center, spacing: Metrics.spacingMedium)) {
                    PosterImage(path: show.posterPath)
                        .frame(width: SearchViewConstants.Camera.foundPosterWidth)
                    VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
                        Text(show.name)
                            .font(.title2.bold())
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityAddTraits(.isHeader)
                        GlassActionButton(title: "Open", style: .prominent) { onOpen(show) }
                            .accessibilityIdentifier(AccessibilityID.Search.openFound)
                        Button(action: onKeepLooking) {
                            Text("Not This One")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity, minHeight: Metrics.controlHeight)
                        }
                        .secondaryActionStyle()
                        .tint(.white)
                        .accessibilityIdentifier(AccessibilityID.Search.keepLooking)
                    }
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if shows.count > 1 { others }
        }
    }

    private var others: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Text("Or One of These")
                .font(.subheadline.weight(.semibold))
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Metrics.spacingSmall) {
                    ForEach(shows.dropFirst(), id: \.id) { show in
                        Button { onOpen(show) } label: {
                            PosterImage(path: show.posterPath)
                                .frame(width: SearchViewConstants.Camera.otherPosterWidth)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(Text(show.name))
                        .accessibilityIdentifier(AccessibilityID.Search.otherFound(show.id))
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// What to try when a picture had no show in it.
struct NothingFoundCard: View {
    let onKeepLooking: () -> Void

    var body: some View {
        CameraCard {
            Text("No Show Found")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Get closer, with the show's title in the picture.")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            GlassActionButton(title: "Try Again", style: .prominent, action: onKeepLooking)
                .controlSize(.large)
                .accessibilityIdentifier(AccessibilityID.Search.keepLooking)
        }
    }
}

/// The card the camera's answers sit on, over what it saw: a material, since its buttons are the glass.
private struct CameraCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        // Scrolls only when the largest text makes it taller than the screen.
        ViewThatFits(in: .vertical) {
            card
            ScrollView { card }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingMedium) { content }
            .padding(Metrics.spacingLarge)
            .frame(maxWidth: Metrics.formMaxWidth, alignment: .leading)
            .background(.thickMaterial, in: .rect(cornerRadius: SearchViewConstants.Camera.cardCornerRadius, style: .continuous))
            .pageMargins()
            .padding(.bottom, Metrics.spacingMedium)
            .accessibilityElement(children: .contain)
    }
}

#Preview {
    VStack {
        FoundShowCard(shows: [ShowRef(id: 1, name: "Severance", posterPath: nil), ShowRef(id: 2, name: "Silo", posterPath: nil)]) { _ in
        } onKeepLooking: {}
        NothingFoundCard {}
    }
}
