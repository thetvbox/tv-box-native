import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Everyone in the group, A to Z with a section index, searchable by name, with follows a tap, swipe, or long-press away.
struct MembersView: View {
    let model: MembersModel
    @State private var query = ""

    var body: some View {
        content
            .navigationTitle("Members")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Name or username"))
            .accessibilityIdentifier(AccessibilityID.Members.screen)
            .task { await model.load() }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loaded:
            let sections = model.sections(matching: query)
            if sections.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                list(sections)
            }
        case .failed:
            ContentUnavailableView {
                Label("Couldn't Load Members", systemImage: AppSymbols.warning)
            } description: {
                model.loadError.map { Text($0) } ?? Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") { Task { await model.load() } }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier(AccessibilityID.Members.retry)
            }
        default:
            ProgressView()
                .controlSize(.large)
        }
    }

    private func list(_ sections: [MemberSection]) -> some View {
        List {
            if let message = model.loadError {
                Section {
                    ErrorText(message: message, alignment: .center)
                }
                .listRowBackground(Color.clear)
            }
            ForEach(sections) { section in
                Section {
                    ForEach(section.members) { member in
                        MemberRow(member: member, model: model)
                    }
                } header: {
                    SectionTitle(Text(verbatim: section.letter))
                }
                .sectionIndexLabel(Text(verbatim: section.letter))
            }
        }
        .listSectionIndexVisibility(.visible)
        .refreshable { await model.refresh() }
    }
}

#Preview {
    NavigationStack {
        MembersView(model: AppEnvironment(mode: .uiTest(.watching)).data.members.directory(for: AppUser.sample().id))
    }
}
