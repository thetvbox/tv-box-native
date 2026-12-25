import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// Every genre as a wide tile of a popular show in it, two across, each browsing its popular shows.
struct GenreGrid: View {
    let model: SearchModel
    let onPick: (TmdbGenre) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("Browse by Genre"))
            // Not a lazy grid: on iOS 26 one inside Search's lazy page can lay itself out forever and freeze the app.
            TileGrid(minimumWidth: SearchViewConstants.genreTileHeight, spacing: Metrics.spacingSmall, columns: columns) {
                ForEach(model.genres, id: \.id) { genre in
                    Button { onPick(genre) } label: {
                        GenreTile(genre: genre, artworkPath: model.genreArtwork[genre.id])
                    }
                    .buttonStyle(.pressable)
                    .accessibilityHint(Text("Shows popular \(genre.name) shows."))
                }
            }
        }
        .pageMargins()
        .motionSensitiveAnimation(.easeOut, value: model.genreArtwork)
        .task(id: model.facetsRead) { await model.loadGenreArtwork() }
    }

    private var columns: Int {
        guard !typeSize.isAccessibilitySize else { return 1 }
        return sizeClass == .regular ? SearchViewConstants.wideGenreColumns : SearchViewConstants.genreColumns
    }
}

/// A genre's symbol and name over its artwork, or on a plain card until there is some.
private struct GenreTile: View {
    let genre: TmdbGenre
    let artworkPath: String?

    var body: some View {
        // Words sit under the artwork's own bottom shade, so they read on any picture; without one they take the page's colours.
        Label(genre.name, systemImage: GenreSymbol.name(for: genre))
            .labelStyle(GenreTileLabelStyle())
            .foregroundStyle(artworkPath == nil ? Color.primary : .white)
            .padding(Metrics.spacingSmall)
            .frame(
                maxWidth: .infinity, minHeight: SearchViewConstants.genreTileHeight, maxHeight: .infinity, alignment: .bottomLeading
            )
            .background {
                if let artworkPath {
                    RemoteImage(url: TmdbImage.backdrop(artworkPath, size: .w500)) { Palette.quietFill }
                        .overlay {
                            LinearGradient(
                                colors: [.clear, .black.opacity(SearchViewConstants.genreShade)],
                                startPoint: .top, endPoint: .bottom
                            )
                        }
                        .background(.black)
                        .transition(.opacity)
                } else {
                    Palette.quietFill
                }
            }
            .clipShape(.rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
            .contentShape(.rect(cornerRadius: Metrics.cardCornerRadius, style: .continuous))
            .accessibilityElement(children: .combine)
    }
}

private struct GenreTileLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingBullet) {
            configuration.icon
                .imageScale(.small)
            configuration.title
                .multilineTextAlignment(.leading)
        }
        .font(TextRole.rowTitle.font)
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.searchModel
    ScrollView { GenreGrid(model: model) { _ in } }
        .task { await model.loadFacets() }
}
