import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import UniformTypeIdentifiers

/// Takes someone who came from a friend's link to that friend: the website copies the link on the way to the App Store, to paste here.
struct FriendInvitation: View {
    let routes: AppRoutes
    @State private var isUnreadable = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            if let friend = routes.personToOpen {
                Label("@\(friend)'s profile opens next", systemImage: PeopleViewConstants.Symbol.following)
                    .font(.subheadline.weight(.semibold))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityID.FirstPicks.invitedBy)
            } else {
                paste
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .motionSensitiveAnimation(.snappy, value: routes.personToOpen)
        .sensoryFeedback(.success, trigger: routes.personToOpen)
    }

    private var paste: some View {
        Group {
            Text("Did a friend invite you? Paste their link, and you'll go to them next.")
                .foregroundStyle(Palette.secondaryText)
            PasteButton(supportedContentTypes: [.url, .plainText]) { providers in
                Task { await open(providers) }
            }
            .buttonBorderShape(.capsule)
            .accessibilityIdentifier(AccessibilityID.FirstPicks.pasteInvite)
            if isUnreadable {
                ErrorText(message: String(localized: "That isn't a link to someone on TV Box."), alignment: .leading)
            }
        }
    }

    private func open(_ providers: [NSItemProvider]) async {
        for provider in providers {
            guard let text = await Self.text(of: provider), case .profilePage(let username) = WebLink(in: text) else { continue }
            isUnreadable = false
            return routes.openPerson(username)
        }
        isUnreadable = true
    }

    /// Whether a link was copied, which iOS says without showing what it is or asking.
    static func isLinkCopied() async -> Bool {
        let link = \UIPasteboard.DetectedValues.probableWebURL
        return (try? await UIPasteboard.general.detectedPatterns(for: [link]).contains(link)) ?? false
    }

    private static func text(of provider: NSItemProvider) async -> String? {
        let type: UTType = provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) ? .url : .plainText
        return await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(for: type) { data, _ in
                continuation.resume(returning: data.flatMap { String(data: $0, encoding: .utf8) })
            }
        }
    }
}

#Preview {
    let environment = PreviewSamples.environment(.ready)
    environment.routes.openPerson("ada")
    return FriendInvitation(routes: environment.routes)
        .padding()
}
