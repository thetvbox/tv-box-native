import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Friends' faces and names under the scores, "Rated by ada, sam, and 2 others", opening who gave what.
struct FriendsWhoRated: View {
    let ratings: [MemberRating]
    let open: () -> Void
    @ScaledMetric(relativeTo: .footnote) private var faceSize = ShowDetailViewConstants.friendFaceSize

    private var names: [String] {
        ratings.compactMap(\.username)
    }

    var body: some View {
        Button(action: open) {
            HStack(spacing: Metrics.spacingXSmall) {
                HStack(spacing: -faceSize * ShowDetailViewConstants.friendFaceOverlap) {
                    ForEach(names.prefix(ShowDetailViewConstants.friendFaces), id: \.self) { name in
                        Monogram(name: PersonName(username: name), size: faceSize)
                            .overlay { Circle().strokeBorder(.background, lineWidth: ShowDetailViewConstants.friendFaceRing) }
                    }
                }
                label
                    .textRole(.meta)
                    .multilineTextAlignment(.leading)
                Image(systemName: ShowDetailViewConstants.Symbol.disclosure)
                    .imageScale(.small)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Shows who rated it."))
        .accessibilityIdentifier(AccessibilityID.ShowDetail.friendsWhoRated)
    }

    /// The first two by name, then how many more.
    private var label: Text {
        let named = Array(names.prefix(ShowDetailViewConstants.friendNames))
        let more = ratings.count - named.count
        guard !named.isEmpty else { return Text("Rated by ^[\(more) member](inflect: true)") }
        let others = more > 0 ? [String(AttributedString(localized: "^[\(more) other](inflect: true)").characters)] : []
        return Text("Rated by \((named + others).formatted(.list(type: .and)))")
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    FriendsWhoRated(ratings: model.friendRatings) {}
        .padding()
        .task { await model.load() }
}
