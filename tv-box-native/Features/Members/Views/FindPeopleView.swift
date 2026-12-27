import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Finding people by name or username, never by browsing everyone: a search field over inviting friends and following people back.
struct FindPeopleView: View {
    let user: AppUser
    let directory: MembersModel
    @State private var finder: FindPeopleModel
    @State private var query = ""
    @State private var showingCode = false

    init(user: AppUser, directory: MembersModel, finder: @autoclosure () -> FindPeopleModel) {
        self.user = user
        self.directory = directory
        _finder = State(initialValue: finder())
    }

    var body: some View {
        content
            .navigationTitle("Find People")
            .readableContentWidth()
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Name or username"))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .accessibilityIdentifier(AccessibilityID.Members.screen)
            .task { await directory.load() }
            .task(id: query) { await finder.search(query) }
            .sheet(isPresented: $showingCode) { MyCodeView(user: user) }
    }

    @ViewBuilder private var content: some View {
        if FindPeopleModel.searchable(query) == nil {
            start
        } else {
            PeopleFound(user: user, finder: finder, query: query) { found in
                List(found) { member in
                    MemberRow(member: member, model: directory)
                }
            }
        }
    }

    private var start: some View {
        List {
            FollowRequestsLink(requests: directory.requests)
            Section {
                InviteLink(user: user) {
                    SettingsLabel("Invite Friends", symbol: PeopleViewConstants.Symbol.invite, tint: .blue)
                }
                Button { showingCode = true } label: {
                    SettingsLabel("My Code", symbol: PeopleViewConstants.Symbol.code, tint: .indigo)
                }
                .accessibilityIdentifier(AccessibilityID.Members.myCode)
            } footer: {
                Text("Search for someone by name or username, or send them your link.")
                    .foregroundStyle(Palette.secondaryText)
            }
            if !directory.toFollowBack.isEmpty {
                Section {
                    ForEach(directory.toFollowBack) { member in
                        MemberRow(member: member, model: directory)
                    }
                } header: {
                    SectionTitle("Follow Back")
                }
            }
            if let message = directory.loadError {
                ErrorText(message: message, alignment: .center)
                    .listRowBackground(Color.clear)
            }
        }
        .motionSensitiveAnimation(.snappy, value: directory.toFollowBack.map(\.id))
        .pullToRefresh { await directory.refresh() }
    }
}

/// What searching for people found, or why it found no one, shared by Find People and the Search tab.
struct PeopleFound<Rows: View>: View {
    let user: AppUser
    let finder: FindPeopleModel
    let query: String
    @ViewBuilder let rows: ([Member]) -> Rows

    var body: some View {
        // The last people found stay while the next ones load, so the page changes once instead of blinking.
        if finder.phase == .failed {
            LoadFailureView(title: "Couldn't Search", message: finder.errorMessage, retryID: AccessibilityID.Members.retry) {
                await finder.search(query)
            }
        } else if !finder.results.isEmpty {
            rows(finder.results)
        } else if finder.phase == .loaded {
            ContentUnavailableView {
                Label("No One Found", systemImage: PeopleViewConstants.Symbol.noOneFound)
            } description: {
                Text("Check the spelling, or invite them to TV Box.")
                    .foregroundStyle(Palette.secondaryText)
            } actions: {
                InviteLink(user: user) { Text("Invite Friends") }
                    .prominentActionStyle()
            }
        } else {
            LoadingIndicator()
        }
    }
}

#Preview {
    let members = PreviewSamples.members
    NavigationStack {
        FindPeopleView(user: PreviewSamples.user, directory: members.directory(for: PreviewSamples.user.id), finder: members.peopleFinder())
    }
}
