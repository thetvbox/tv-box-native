import SwiftUI

/// What Siri and Shortcuts show for What's Next: each waiting episode with how far through its show the member is.
struct UpNextSnippet: View {
    let episodes: [WaitingEpisode]

    var body: some View {
        VStack(alignment: .leading, spacing: IntentsLayout.rowSpacing) {
            ForEach(episodes) { episode in
                VStack(alignment: .leading, spacing: IntentsLayout.lineSpacing) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(episode.showName)
                            .font(.headline)
                        Spacer(minLength: 0)
                        Text(episode.code)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: episode.progress)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(episode.showName), season \(episode.season), episode \(episode.number)", bundle: .module))
                .accessibilityValue(Text(episode.progress, format: .percent.precision(.fractionLength(0))))
            }
        }
        .padding()
    }
}

#Preview {
    UpNextSnippet(episodes: [
        WaitingEpisode(
            showID: 1, showName: "Severance", posterPath: nil, season: 2, number: 5, title: nil, isNew: true, watched: 14, total: 19
        )
    ])
}
