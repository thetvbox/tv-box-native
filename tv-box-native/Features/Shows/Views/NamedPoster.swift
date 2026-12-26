import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show as its poster with its name in full beneath, the same wherever shows stand in a grid or on a shelf.
struct NamedPoster: View {
    let show: ShowRef
    /// The service it streams on, as a badge on the poster's corner.
    var provider: ResolvedProvider?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            PosterImage(path: show.posterPath)
                .overlay(alignment: .bottomTrailing) {
                    if let provider {
                        ProviderBadge(provider: provider, size: ShowsViewConstants.rowBadgeSize)
                            .padding(ShowsViewConstants.rowBadgeInset)
                    }
                }
            Text(show.name)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
        .showEntity(show.id)
    }
}

#Preview {
    NamedPoster(show: ShowRef(id: 0, name: "Slow Horses", posterPath: nil))
        .frame(width: ShowsViewConstants.gridMinimumWidth)
}
