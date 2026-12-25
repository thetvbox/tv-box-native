import SwiftUI
import TVBoxDesignSystem
import TVBoxShowDetail

/// Who in the group rated the show or a season and how, highest first, with the member's own row marked.
struct MemberRatingsSheet: View {
    let title: LocalizedStringKey
    let ratings: [MemberRating]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(ratings) { rating in
                row(rating)
                    .solidListRow()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    CloseButton { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .accessibilityIdentifier(AccessibilityID.ShowDetail.memberRatings)
    }

    private func row(_ rating: MemberRating) -> some View {
        let username = rating.username ?? ""
        return HStack(spacing: Metrics.spacingSmall) {
            Monogram(name: PersonName(username: username), size: ShowDetailViewConstants.groupMonogramSize)
            VStack(alignment: .leading, spacing: 0) {
                name(of: rating)
                    .font(.body.weight(.semibold))
                if let seasons = rating.seasonCount {
                    Text("From ^[\(seasons) season rating](inflect: true)")
                        .textRole(.meta)
                }
            }
            Spacer(minLength: Metrics.spacingSmall)
            StarsLabel(rating: rating.rating)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.accent)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func name(of rating: MemberRating) -> some View {
        if rating.isYou {
            Text("You")
        } else if let username = rating.username, !username.isEmpty {
            Text(verbatim: "@\(username)")
        } else {
            Text("A former member")
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.showDetail()
    MemberRatingsSheet(title: "Group Ratings", ratings: model.memberRatings())
        .task { await model.load() }
}
