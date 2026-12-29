import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxSocial

/// Under what a search found: the same words looked up among people on TV Box, for whoever was after a friend.
struct SearchFriendRow: View {
    let name: String
    let onFind: () -> Void

    /// What was typed when it could be someone's name or username, and not a sentence about a show.
    static func name(in query: String) -> String? {
        let name = query.trimmed
        let isShort = name.split(separator: " ").count <= SearchViewConstants.friendNameWords
        return isShort && FindPeopleModel.searchable(name) != nil ? name : nil
    }

    var body: some View {
        Button(action: onFind) {
            HStack(spacing: Metrics.spacingSmall) {
                IconTile(symbol: PeopleViewConstants.Symbol.find, tint: .blue)
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text("Looking for a Friend?")
                        .textRole(.rowTitle)
                    Text("Find “\(name)” on TV Box")
                        .textRole(.rowDetail)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(Metrics.spacingMedium)
            .cardBackground()
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityID.Search.findFriend)
    }
}

#Preview {
    SearchFriendRow(name: "linus") {}
        .padding()
}
