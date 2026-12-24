import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch
import TVBoxShowDetail

/// Catch Me Up where it's offered, then the show's genres, each opening Search filtered to it, like a genre link in the TV app.
struct GenreChips: View {
    let model: ShowDetailModel
    @Environment(\.appRoutes) private var routes

    var body: some View {
        let genres = model.show?.genres ?? []
        if let routes, !genres.isEmpty || model.canCatchUp {
            ChipRow {
                if model.canCatchUp { CatchUpButton(model: model) }
                ForEach(genres, id: \.id) { genre in
                    Button { routes.browse(genre) } label: {
                        Label(genre.name, systemImage: GenreSymbol.name(for: genre))
                    }
                    .buttonStyle(.chip)
                    .accessibilityHint(Text("Shows more \(genre.name) shows in Search."))
                    .accessibilityIdentifier(AccessibilityID.ShowDetail.genre(genre.id))
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.genres)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    GenreChips(model: model)
        .environment(\.appRoutes, AppRoutes())
        .padding()
        .task { await model.load() }
}
