import SafariServices
import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxShowDetail

/// What IMDb, Rotten Tomatoes, and the group make of the show, as chips on one line that each open more without leaving the app.
struct ScoreStrip: View {
    let model: ShowDetailModel
    @State private var showingRatings = false
    @State private var page: WebPage?
    /// Keeps the sites' connections warm while the page is open, so they open at once.
    @State private var warmth: SFSafariViewController.PrewarmingToken?
    @Namespace private var chips

    var body: some View {
        // A stack rather than a group, which a list row takes apart, dropping the pages and sheets the chips open.
        VStack(spacing: 0) {
            if !model.scoresSettled {
                // Holds the scores' place while they load, so nothing below jumps when they land.
                ChipRow {
                    ForEach(0..<ShowDetailViewConstants.placeholderScores, id: \.self) { _ in
                        Button {} label: { Text(verbatim: ShowDetailViewConstants.placeholderScore) }
                            .buttonStyle(.chip)
                    }
                }
                .redacted(reason: .placeholder)
                .placeholderBreathing()
                .accessibilityHidden(true)
            } else if hasScores {
                ChipRow { scores }
            }
        }
        .motionSensitiveAnimation(.snappy, value: model.scoresSettled)
        .onChange(of: sites, initial: true) { _, sites in
            guard !sites.isEmpty else { return }
            warmth = SFSafariViewController.prewarmConnections(to: sites)
        }
        .onDisappear { warmth?.invalidate() }
        .inAppBrowser($page, from: chips)
        .sheet(isPresented: $showingRatings) {
            MemberRatingsSheet(title: "Group Ratings", ratings: model.memberRatings())
        }
    }

    private var hasScores: Bool {
        model.groupRating != nil || !sites.isEmpty
    }

    private var sites: [URL] {
        [model.externalRatings?.imdbRating == nil ? nil : model.imdbURL, model.rottenTomatoesURL].compactMap { $0 }
    }

    @ViewBuilder private var scores: some View {
        if let imdb = model.externalRatings?.imdbRating, let url = model.imdbURL {
            let value = imdb.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            site(url, id: AccessibilityID.ShowDetail.imdb) {
                Text("\(Text("IMDb").foregroundStyle(Palette.secondaryText)) \(value)")
            }
            .accessibilityLabel(Text("IMDb rating, \(value) out of 10"))
        }
        if let url = model.rottenTomatoesURL {
            let score = model.externalRatings?.rottenTomatoesScore
            site(url, id: AccessibilityID.ShowDetail.rottenTomatoes) {
                if let score {
                    Text("\(Text(verbatim: ShowDetailViewConstants.tomato)) \(score)%")
                } else {
                    Text("\(Text(verbatim: ShowDetailViewConstants.tomato)) Reviews")
                }
            }
            .accessibilityLabel(score.map { Text("Rotten Tomatoes, \($0) percent") } ?? Text("Rotten Tomatoes reviews"))
        }
        if let group = model.groupRating {
            let average = group.average.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits)))
            Button { showingRatings = true } label: {
                HStack(spacing: Metrics.spacingBullet) {
                    Label { Text(verbatim: average) } icon: { Image(systemName: ShowDetailViewConstants.Symbol.starFull) }
                    FriendFaces(names: model.friendRatings.compactMap(\.username))
                }
            }
            .buttonStyle(.chip)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Group rating, \(average) stars from ^[\(group.count) rating](inflect: true)"))
            .accessibilityHint(Text("Shows who rated it."))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(AccessibilityID.ShowDetail.groupScore)
        }
    }

    /// A chip that grows into its site.
    private func site(_ url: URL, id: String, @ViewBuilder label: () -> some View) -> some View {
        Button { page = WebPage(url: url, source: id) } label: { label() }
            .buttonStyle(.chip)
            .matchedTransitionSource(id: id, in: chips)
            .accessibilityHint(Text("Opens its page here in the app."))
            .accessibilityIdentifier(id)
    }
}

/// A few friends' faces tucked under one another.
private struct FriendFaces: View {
    let names: [String]
    @ScaledMetric(relativeTo: .footnote) private var size = ShowDetailViewConstants.friendFaceSize

    var body: some View {
        if !names.isEmpty {
            HStack(spacing: -size * ShowDetailViewConstants.friendFaceOverlap) {
                ForEach(names.prefix(ShowDetailViewConstants.friendFaces), id: \.self) { name in
                    Monogram(name: PersonName(username: name), size: size)
                        .overlay { Circle().strokeBorder(.background, lineWidth: ShowDetailViewConstants.friendFaceRing) }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    ScoreStrip(model: model)
        .padding()
        .task { await model.load() }
}
