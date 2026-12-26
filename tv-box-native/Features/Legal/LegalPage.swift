import SwiftUI
import TVBoxDesignSystem

/// The legal pages TV Box shows before sign-in and in Settings.
enum LegalDocument: String, Identifiable {
    case terms
    case privacy

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .terms: "Terms of Use"
        case .privacy: "Privacy Policy"
        }
    }

    /// The title linking to the website's copy, kept on one line so a link never breaks in two inside a sentence.
    var link: AttributedString {
        var link = AttributedString(String(localized: title).replacing(" ", with: LegalConstants.nonBreakingSpace))
        link.link = URL(string: LegalConstants.website + rawValue)
        return link
    }

    /// The document a link to the website's copy opens.
    init?(link: URL) {
        self.init(rawValue: link.lastPathComponent)
    }

    @ViewBuilder var page: some View {
        switch self {
        case .terms: TermsOfUseView()
        case .privacy: PrivacyPolicyView()
        }
    }
}

extension LegalConstants {
    /// The developer's address as a mail link, set on the text since markdown can't link an interpolated address.
    static var contactLink: AttributedString {
        var link = AttributedString(contactEmail)
        link.link = contactURL
        return link
    }
}

/// A legal page laid out for reading: a title and date, then its sections.
struct LegalPage<Content: View>: View {
    let navigationTitle: LocalizedStringKey
    let title: LocalizedStringKey
    let updated: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingExtraLarge) {
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    Text(title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Last updated \(updated)")
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
                content
            }
            .padding(Metrics.spacingReadingInset)
        }
        .navigationTitle(navigationTitle)
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A headed section of a legal page.
struct LegalSection<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
                content
            }
            .font(.subheadline)
            .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// One point in a legal section, its lead in bold.
struct LegalBullet: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    init(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.spacingBullet) {
            Text(LegalConstants.bulletGlyph)
                .accessibilityHidden(true)
            Text("\(Text(title).foregroundStyle(.primary).fontWeight(.medium)): \(Text(detail))")
        }
    }
}

#Preview {
    LegalPage(navigationTitle: "Terms of Use", title: "Terms of Use", updated: "December 25, 2026") {
        LegalSection("A Section") {
            LegalBullet("A point", "and what it means.")
        }
    }
}
