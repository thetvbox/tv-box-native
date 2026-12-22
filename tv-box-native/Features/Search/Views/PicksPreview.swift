import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// One line saying what the picks come from, such as "Popular now in Crime and Drama".
struct PicksSummary: View {
    let picks: PicksModel

    var body: some View {
        line
            .textRole(.meta)
            .contentTransition(.opacity)
    }

    private var line: Text {
        let genres = picks.leanings
        guard !genres.isEmpty else { return Text("What's popular right now") }
        let named = genres.formatted(.list(type: .and))
        return switch picks.tuning.age {
        case .new: Text("New this year in \(named)")
        case .current: Text("Popular now in \(named)")
        case .any: Text("Old and new in \(named)")
        }
    }
}

/// The picks as a row of small posters at the top of Tune Picks, moving into their new order as each change lands.
struct PicksPreview: View {
    let picks: PicksModel

    var body: some View {
        PosterStrip(shows: shows, isLoading: picks.phase != .loaded) {
            if picks.phase == .loaded, shows.isEmpty {
                Text("Nothing fits that right now. Let more in below.")
                    .textRole(.meta)
            } else {
                PicksSummary(picks: picks)
            }
        }
    }

    private var shows: [ShowRef] { picks.picks.map(\.show.ref) }
}

#Preview {
    @Previewable @State var search = PreviewSamples.searchModel
    @Previewable @State var picks = PreviewSamples.picks
    PicksPreview(picks: picks)
        .task { await PreviewSamples.fill(picks, from: search) }
}
