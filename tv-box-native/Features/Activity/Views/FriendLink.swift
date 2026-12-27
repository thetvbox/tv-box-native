import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// A friend's face and name over what they did or are watching, opening their profile; a long press follows, compares, and more.
struct FriendLink<Detail: View>: View {
    let userID: UUID
    let username: String?
    let model: ActivityModel
    /// Whether they did something since the last visit.
    var hasNews = false
    @ViewBuilder let detail: Detail
    // periphery:ignore - read through its binding
    @State private var leaving: Member?

    var body: some View {
        if let member = model.member(userID) {
            NavigationLink(value: PeopleRoute.member(MemberRoute(member))) { label }
                .buttonStyle(.plain)
                .accessibilityHint(Text("Opens their profile."))
                .accessibilityIdentifier(AccessibilityID.Activity.friend(member.username))
                .contextMenu { PersonActions(member: member, model: model, leaving: $leaving) }
                .confirmsUnfollow($leaving) { await model.unfollow($0) }
        } else {
            label
        }
    }

    private var label: some View {
        HStack(spacing: Metrics.spacingSmall) {
            ActorMonogram(id: userID, model: model, size: ActivityViewConstants.rowMonogramSize)
            AdaptiveStack(
                regular: HStackLayout(alignment: .firstTextBaseline, spacing: Metrics.spacingXSmall),
                accessible: VStackLayout(alignment: .leading, spacing: 0)
            ) {
                HStack(spacing: Metrics.spacingXSmall) {
                    Text(model.displayName(of: userID, fallback: username))
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    if hasNews { newDot }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                detail
            }
        }
        .frame(minHeight: Metrics.minimumTapTarget)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var newDot: some View {
        Circle()
            .fill(Palette.accent)
            .frame(width: ActivityViewConstants.newDotSize, height: ActivityViewConstants.newDotSize)
            .accessibilityLabel(Text("New"))
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        FriendLink(userID: PreviewSamples.user.id, username: nil, model: model, hasNews: true) { Text(verbatim: "2 hours ago") }
    }
    .task { await model.load() }
}
