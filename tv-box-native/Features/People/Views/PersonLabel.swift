import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// Someone's face, name, and a line about them, as every list of people shows them.
struct PersonLabel: View {
    let member: Member
    /// "@ada", or more once there's more to say, such as "@ada · Follows you".
    var detail: Text?

    var body: some View {
        HStack(spacing: Metrics.spacingSmall) {
            Monogram(name: PersonName(member), size: PeopleViewConstants.rowMonogramSize)
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(PersonName(member).full)
                    .font(.body.weight(.semibold))
                (detail ?? Text(verbatim: "@\(member.username)"))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.directory
    List(model.members) { PersonLabel(member: $0) }
        .task { await model.load() }
}
