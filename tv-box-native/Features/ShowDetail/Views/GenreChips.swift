import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch
import TVBoxShowDetail

/// The show's genres as a row of chips, each opening Search filtered to it, like a genre link in the TV app.
struct GenreChips: View {
    let genres: [TmdbGenre]
    @Environment(\.appRoutes) private var routes

    var body: some View {
        if !genres.isEmpty, let routes {
            ChipRow {
                ForEach(genres, id: \.id) { genre in
                    Button { routes.browse(genre) } label: {
                        Label(genre.name, systemImage: GenreSymbol.name(for: genre))
                    }
                    .buttonStyle(.chip)
                    .accessibilityHint(Text("Shows more \(genre.name) shows in Search."))
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.genre(genre.id))
                }
            }
            .pageMargins()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.genres)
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
