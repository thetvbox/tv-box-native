import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A show in a profile list: a poster, the name, a line about it, and an optional rating; VoiceOver hears the line in full words.
struct ShowRow: View {
    let name: String
    let posterPath: String?
    let detail: Text
    var spokenDetail: Text?
    var rating: Double?
    var provider: ResolvedProvider?

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            PosterImage(path: posterPath, size: .w154, compact: true)
                .frame(width: ProfileViewConstants.rowPosterWidth)
                .overlay(alignment: .bottomTrailing) {
                    if let provider {
                        ProviderBadge(provider: provider, size: ShowsViewConstants.rowBadgeSize)
                            .padding(ShowsViewConstants.rowBadgeInset)
                    }
                }
            AdaptiveStack(accessible: VStackLayout(alignment: .leading, spacing: Metrics.spacingTiny)) {
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(name)
                        .font(.body.weight(.semibold))
                    detail
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                stars
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }

    /// The rating beside the name, or under it at the largest text sizes so the name keeps its width.
    @ViewBuilder private var stars: some View {
        if let rating {
            StarsLabel(rating: rating)
                .font(.subheadline.weight(.semibold))
        }
    }

    private var spokenLabel: Text {
        var line = Text("\(Text(name)), \(spokenDetail ?? detail)")
        if let rating { line = Text("\(line), \(rating, format: .number) stars") }
        guard let provider else { return line }
        return Text("\(line), streaming on \(ServiceName.display(provider.name))")
    }
}

#Preview {
    List {
        ShowRow(name: "Severance", posterPath: nil, detail: Text("Finished 2 days ago"), rating: 4.5)
        ShowRow(name: "The Bear", posterPath: nil, detail: Text("Added Mar 2, 2026"))
    }
}
