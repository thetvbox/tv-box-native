import SwiftUI
import TVBoxDesignSystem

/// One open-source package TV Box ships with, and the license it's used under.
struct Acknowledgement: Decodable, Identifiable, Hashable {
    let name: String
    let url: URL
    let license: String
    let text: String

    var id: String { name }

    /// The packages bundled with the app, read from its acknowledgements file.
    static let all: [Acknowledgement] = Bundle.main
        .url(forResource: LegalConstants.acknowledgementsName, withExtension: LegalConstants.acknowledgementsExtension)
        .flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode([Acknowledgement].self, from: $0) } ?? []
}

/// The open-source packages and their licenses, like Settings › General › Legal & Regulatory on iPhone.
struct AcknowledgementsView: View {
    var body: some View {
        List(Acknowledgement.all) { package in
            NavigationLink {
                LicenseView(package: package)
            } label: {
                LabeledContent(package.name, value: package.license)
            }
        }
        .navigationTitle("Acknowledgements")
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A package's full license, selectable so it can be copied.
private struct LicenseView: View {
    let package: Acknowledgement

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingMedium) {
                Link(package.url.absoluteString, destination: package.url)
                    .font(.subheadline)
                Text(verbatim: package.text)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Metrics.spacingReadingInset)
        }
        .navigationTitle(package.name)
        .readableContentWidth()
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { AcknowledgementsView() }
}
