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
            ChipRow { scores }
        }
        .motionSensitiveAnimation(.snappy, value: model.externalRatings)
        .motionSensitiveAnimation(.snappy, value: model.groupRating)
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

    private var sites: [URL] {
        [model.imdbURL, model.rottenTomatoesURL].compactMap { $0 }
    }

    /// Both sites are there from the first frame, their numbers filling in as they arrive; the group's joins at the end.
    @ViewBuilder private var scores: some View {
        if let url = model.imdbURL {
            let value = model.externalRatings?.imdbRating
                .map { $0.formatted(.number.precision(.fractionLength(ShowDetailViewConstants.ratingFractionDigits))) }
            let name = Text("IMDb").foregroundStyle(Palette.secondaryText)
            site(url, id: AccessibilityID.ShowDetail.imdb) {
                if let value {
                    Text("\(name) \(value)")
                } else {
                    unscored(name, placeholder: ShowDetailViewConstants.placeholderRating)
                }
            }
            .accessibilityLabel(value.map { Text("IMDb rating, \($0) out of 10") } ?? Text("IMDb"))
        }
        if let url = model.rottenTomatoesURL {
            let critics = model.externalRatings?.rottenTomatoesScore
            let audience = critics == nil ? model.externalRatings?.audienceScore : nil
            let emoji = Text(verbatim: audience == nil ? ShowDetailViewConstants.tomato : ShowDetailViewConstants.popcorn)
            site(url, id: AccessibilityID.ShowDetail.rottenTomatoes) {
                if let percent = critics ?? audience {
                    Text("\(emoji) \(percent)%")
                } else {
                    unscored(model.scoresRead ? Text("\(emoji) Reviews") : emoji, placeholder: ShowDetailViewConstants.placeholderPercent)
                }
            }
            .accessibilityLabel(spoken(critics: critics, audience: audience))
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

    /// The site's name with a breathing stand-in for its number while that's read, and alone once no service has one.
    private func unscored(_ name: Text, placeholder: String) -> some View {
        HStack(spacing: Metrics.spacingTiny) {
            name
            if !model.scoresRead {
                Text(verbatim: placeholder)
                    .redacted(reason: .placeholder)
                    .placeholderBreathing()
            }
        }
    }

    private func spoken(critics: Int?, audience: Int?) -> Text {
        if let critics { return Text("Rotten Tomatoes, \(critics) percent") }
        if let audience { return Text("Rotten Tomatoes audience, \(audience) percent") }
        return Text("Rotten Tomatoes reviews")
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
