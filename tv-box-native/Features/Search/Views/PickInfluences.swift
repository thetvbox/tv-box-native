import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The shows behind the picks: what the member asked for more or less like, then what they watched, each with a switch.
struct PickInfluences: View {
    let picks: PicksModel

    var body: some View {
        Form {
            asked("More Like", picks.tuning.moreLike)
            asked("Less Like", picks.tuning.lessLike)
            Section {
                ForEach(picks.influences, id: \.id) { show in
                    Toggle(isOn: Binding { picks.counts(show) } set: { _ in Task { await picks.toggle(influence: show) } }) {
                        row(show)
                    }
                }
            } header: {
                SectionTitle("Watched and Rated")
            } footer: {
                Text("Turn off a show that shouldn't shape your picks, like one someone else watched.")
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .navigationTitle("Based On")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func asked(_ title: LocalizedStringKey, _ shows: [ShowRef]) -> some View {
        if !shows.isEmpty {
            Section {
                ForEach(shows, id: \.id) { show in
                    HStack {
                        row(show)
                        Spacer()
                        Button("Remove \(show.name)", systemImage: SearchViewConstants.Symbol.clear) {
                            Task { await picks.forget(show) }
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                    }
                }
            } header: {
                SectionTitle(title)
            }
        }
    }

    private func row(_ show: ShowRef) -> some View {
        HStack(spacing: Metrics.spacingSmall) {
            PosterImage(path: show.posterPath, size: .w154, compact: true)
                .frame(width: SearchViewConstants.influencePosterWidth)
            Text(show.name)
        }
    }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    NavigationStack { PickInfluences(picks: picks) }
        .task { await PreviewSamples.fill(picks, from: search) }
}
