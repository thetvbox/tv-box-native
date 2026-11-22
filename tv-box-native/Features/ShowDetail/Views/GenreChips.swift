import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// The show's genres as tags that wrap onto new lines, each opening Search filtered to it, like a genre link in the TV app.
struct GenreChips: View {
    let genres: [TmdbGenre]
    @Environment(\.appRoutes) private var routes

    var body: some View {
        if !genres.isEmpty, let routes {
            FlowLayout(spacing: Metrics.spacingXSmall) {
                ForEach(genres, id: \.id) { genre in
                    Button { routes.browse(genre) } label: {
                        Label(genre.name, systemImage: ShowDetailViewConstants.Symbol.browse)
                            .labelStyle(TrailingIconLabelStyle())
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal, Metrics.spacingSmall)
                            .padding(.vertical, Metrics.spacingXSmall)
                            .background(Palette.quietFill, in: .capsule)
                            .frame(minHeight: Metrics.minimumTapTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Shows more \(genre.name) shows in Search."))
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.genre(genre.id))
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.genres)
        }
    }
}

/// The title then a small chevron, as a tag that leads somewhere.
private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingTiny) {
            configuration.title
            configuration.icon
                .imageScale(.small)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    GenreChips(genres: model.show?.genres ?? [])
        .environment(\.appRoutes, AppRoutes())
        .padding()
        .task { await model.load() }
}
