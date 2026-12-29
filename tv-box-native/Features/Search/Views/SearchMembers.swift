import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxSocial

/// The members an @name in the Search tab finds, so there's no wrong place to look for someone.
struct SearchMembers: View {
    let user: AppUser
    let directory: MembersModel
    let finder: FindPeopleModel
    let query: String

    var body: some View {
        Group {
            if FindPeopleModel.searchable(query) == nil {
                EmptyState(
                    "Find a Friend", systemImage: PeopleViewConstants.Symbol.find, description: Text("Type a name or username after the @.")
                )
            } else {
                PeopleFound(user: user, finder: finder, query: query) { found in
                    LazyVStack(spacing: Metrics.spacingMedium) {
                        ForEach(found) { member in
                            MemberRow(member: member, model: directory)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(AccessibilityID.Search.members)
                }
            }
        }
        .padding(.top, Metrics.spacingMedium)
        .pageMargins()
        .readableContentWidth()
        .task { await directory.load() }
    }
}

#Preview {
    let members = PreviewSamples.members
    let user = PreviewSamples.user
    let finder = members.peopleFinder()
    NavigationStack {
        ScrollView {
            SearchMembers(user: user, directory: members.directory(for: user.id), finder: finder, query: "@linus")
        }
    }
    .task { await finder.search("@linus") }
}
