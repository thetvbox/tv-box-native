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
            Group {
                if ratings.isEmpty {
                    ContentUnavailableView("No Ratings Yet", systemImage: ShowDetailViewConstants.Symbol.noRatings)
                } else {
                    List(ratings) { rating in
                        row(rating)
                            .solidListRow()
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .accessibilityIdentifier(AccessibilityID.ShowDetail.memberRatings)
    }

    private func row(_ rating: MemberRating) -> some View {
        let username = rating.username ?? ""
        return HStack(spacing: Metrics.spacingSmall) {
            Monogram(name: PersonName(username: username), size: ShowDetailViewConstants.groupMonogramSize, textStyle: .subheadline)
            if rating.isYou {
                Text("You")
                    .font(.body.weight(.semibold))
            } else if username.isEmpty {
                Text("A former member")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
            } else {
                Text(verbatim: "@\(username)")
                    .font(.body.weight(.semibold))
            }
            Spacer(minLength: Metrics.spacingSmall)
            StarsLabel(rating: rating.rating)
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.accent)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    MemberRatingsSheet(title: "Group Ratings", ratings: [])
}
