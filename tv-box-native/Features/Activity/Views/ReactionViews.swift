import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem

/// The six reactions as a palette at the top of an entry's menu, like Tapbacks in Messages; picking one closes the menu.
struct ReactionMenu: View {
    let item: ActivityFeedItem
    let reactions: ReactionsModel

    var body: some View {
        if reactions.canReact(to: item) {
            ControlGroup {
                ForEach(ReactionEmoji.allCases, id: \.self) { emoji in
                    Button {
                        Task { await reactions.toggle(emoji, on: item) }
                    } label: {
                        Label { Text(emoji.name) } icon: { Image(uiImage: emoji.image) }
                    }
                }
            } label: {
                Text("React")
            }
            .controlGroupStyle(.palette)
            .menuActionDismissBehavior(.enabled)
            if let mine = reactions.mine(on: item) {
                Button("Remove Reaction", systemImage: ActivityViewConstants.Symbol.removeReaction) {
                    Task { await reactions.toggle(mine, on: item) }
                }
            }
        }
    }
}

/// The reactions left on an entry, as small capsules under it; tapping one the member can use leaves or takes back theirs.
struct ReactionChips: View {
    let item: ActivityFeedItem
    let reactions: ReactionsModel

    var body: some View {
        let tallies = reactions.tallies(for: item)
        if !tallies.isEmpty {
            HStack(spacing: Metrics.spacingXSmall) {
                ForEach(tallies) { tally in
                    Button {
                        Task { await reactions.toggle(tally.emoji, on: item) }
                    } label: {
                        Text(verbatim: "\(tally.emoji.rawValue) \(tally.count)")
                            .font(.footnote.monospacedDigit().weight(.medium))
                            .padding(.horizontal, ActivityViewConstants.reactionChipPadding)
                            .frame(minHeight: Metrics.chipHeight)
                            .background(fill(tally), in: .capsule)
                            .overlay { if tally.includesMe { Capsule().strokeBorder(.tint) } }
                    }
                    .buttonStyle(.plain)
                    .disabled(!reactions.canReact(to: item))
                    .accessibilityLabel(label(for: tally))
                    .accessibilityAddTraits(tally.includesMe ? .isSelected : [])
                }
            }
            .padding(.leading, ActivityViewConstants.cardPosterWidth + Metrics.spacingSmall)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityID.Activity.reactions(item.id))
            .sensoryFeedback(.selection, trigger: tallies)
        }
    }

    /// The member's own reaction is tinted, like a picked Tapback.
    private func fill(_ tally: ReactionTally) -> AnyShapeStyle {
        tally.includesMe ? AnyShapeStyle(.tint.opacity(ActivityViewConstants.reactionMineOpacity)) : AnyShapeStyle(.fill.tertiary)
    }

    private func label(for tally: ReactionTally) -> Text {
        let count = Text("^[\(tally.count) reaction](inflect: true)")
        return tally.includesMe ? Text("\(tally.emoji.name), \(count), including yours") : Text("\(tally.emoji.name), \(count)")
    }
}

extension ReactionEmoji {
    /// What VoiceOver and the menu call each reaction.
    var name: LocalizedStringResource {
        switch self {
        case .heart: "Love"
        case .laugh: "Ha Ha"
        case .wow: "Wow"
        case .sad: "Sad"
        case .fire: "Fire"
        case .clap: "Applause"
        }
    }

    /// The emoji drawn as a picture, since a menu's palette shows pictures rather than text.
    var image: UIImage {
        let font = UIFont.systemFont(ofSize: ActivityViewConstants.reactionImageSize)
        let text = NSAttributedString(string: rawValue, attributes: [.font: font])
        return UIGraphicsImageRenderer(size: text.size()).image { _ in text.draw(at: .zero) }
    }
}

#Preview {
    @Previewable @State var activity = PreviewSamples.activity
    @Previewable @State var reactions = PreviewSamples.reactions
    List(activity.days.flatMap(\.items)) { item in
        VStack(alignment: .leading) {
            Menu(item.id) { ReactionMenu(item: item, reactions: reactions) }
            ReactionChips(item: item, reactions: reactions)
        }
    }
    .task {
        await activity.load()
        await reactions.load()
    }
}
