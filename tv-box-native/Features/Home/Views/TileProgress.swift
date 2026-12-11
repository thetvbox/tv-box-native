import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// How far through the season the next episode belongs to: one thin line in the app's blue on a quiet track, like the TV app's.
struct TileProgress: View {
    let progress: SeasonProgress
    /// The season the next episode belongs to.
    let season: Int

    var body: some View {
        Capsule()
            .fill(Palette.quietFill)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Palette.prominentFill)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: HomeViewConstants.tileProgressHeight)
            .motionSensitiveAnimation(.snappy, value: fraction)
            .accessibilityHidden(true)
    }

    /// The share of this season watched, from none to all of it.
    private var fraction: CGFloat {
        guard let current = progress.segments.first(where: { $0.seasonNumber == season }), current.total > 0 else { return 0 }
        return CGFloat(current.watched) / CGFloat(current.total)
    }

    /// "Season 3, 4 of 10 watched, earlier seasons all watched" for VoiceOver.
    static func spoken(_ progress: SeasonProgress, season: Int) -> Text {
        guard let current = progress.segments.first(where: { $0.seasonNumber == season }) else { return Text(verbatim: "") }
        let earlier = progress.segments.filter { $0.seasonNumber < season }
        let done = earlier.count(where: \.isComplete)
        let thisSeason = Text("Season \(season), \(current.watched) of \(current.total) watched")
        if earlier.isEmpty { return thisSeason }
        let before = done == earlier.count ? Text("earlier seasons all watched") : Text("\(done) of \(earlier.count) earlier seasons done")
        return Text("\(thisSeason), \(before)")
    }
}

#Preview {
    let progress = SeasonProgress(
        segments: [
            SeasonSegment(seasonNumber: 1, watched: 8, total: 8),
            SeasonSegment(seasonNumber: 2, watched: 10, total: 10),
            SeasonSegment(seasonNumber: 3, watched: 4, total: 10)
        ],
        currentSeasonNumber: 3
    )
    TileProgress(progress: progress, season: 3)
        .padding()
}
