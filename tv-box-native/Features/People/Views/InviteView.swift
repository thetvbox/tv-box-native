import SwiftUI
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem
import TVBoxSocial

/// The one way to bring a friend in: the member's own code to point a camera at, in their own colour, and the same link to send.
struct InviteView: View {
    let user: AppUser
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Metrics.spacingLarge) {
                    card
                    Text("""
                        Friends can point their iPhone camera at this, or you can send them your link. It opens your profile in TV Box, \
                        and helps them get the app first if they don't have it.
                        """)
                        .textRole(.rowDetail)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if let link {
                        ShareLink(
                            item: link,
                            subject: Text("Follow me on TV Box"),
                            message: Text("Follow me on TV Box to see what I'm watching. I'm @\(user.username).")
                        ) {
                            Label("Share My Link", systemImage: AppSymbols.share)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget)
                        }
                        .prominentActionStyle()
                        .accessibilityIdentifier(AccessibilityID.Members.shareLink)
                    }
                }
                .frame(maxWidth: Metrics.formMaxWidth)
                .padding(.vertical, Metrics.spacingLarge)
                .frame(maxWidth: .infinity)
                .pageMargins()
            }
            .navigationTitle("Invite Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    CloseButton { dismiss() }
                }
            }
        }
    }

    private var link: URL? {
        WebLink.profile(user.username)
    }

    /// Always dark on white, which every camera reads, whatever the appearance.
    private var card: some View {
        VStack(spacing: Metrics.spacingMedium) {
            if let link, let code = ProfileCode(link) {
                ProfileCodeArt(code: code, tint: PersonTint.color(for: user.username))
                    .overlay {
                        Monogram(name: PersonName(user), size: PeopleViewConstants.Code.width * PeopleViewConstants.Code.faceShare)
                            .padding(PeopleViewConstants.Code.faceRing)
                            .background(.white, in: .circle)
                    }
                    .frame(width: PeopleViewConstants.Code.width, height: PeopleViewConstants.Code.width)
                    .accessibilityElement()
                    .accessibilityLabel(Text("A code that opens your profile"))
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier(AccessibilityID.Members.code)
            }
            VStack(spacing: Metrics.spacingTiny) {
                Text(PersonName(user).full)
                    .font(.title3.weight(.bold))
                Text(verbatim: "@\(user.username)")
                    .font(.subheadline)
            }
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .frame(maxWidth: PeopleViewConstants.Code.width)
        }
        .padding(PeopleViewConstants.Code.padding)
        .background {
            RoundedRectangle(cornerRadius: PeopleViewConstants.Code.cornerRadius, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(PeopleViewConstants.Code.shadowOpacity), radius: PeopleViewConstants.Code.shadowRadius)
        }
    }
}

/// A profile code drawn as dots with rounded corner marks.
struct ProfileCodeArt: View {
    let code: ProfileCode
    let tint: Color
    private typealias Code = PeopleViewConstants.Code

    var body: some View {
        Canvas { context, canvas in
            let square = canvas.width / CGFloat(code.size)
            let color = GraphicsContext.Shading.color(tint)
            var dots = Path()
            for row in 0..<code.size {
                for column in 0..<code.size where code.isDark(row: row, column: column) && !code.isCornerMark(row: row, column: column) {
                    dots.addEllipse(in: CGRect(x: CGFloat(column) * square, y: CGFloat(row) * square, width: square, height: square))
                }
            }
            context.fill(dots, with: color)
            let far = CGFloat(code.size) - Code.markSquares
            for corner in [CGPoint.zero, CGPoint(x: far, y: 0), CGPoint(x: 0, y: far)] {
                drawMark(at: corner, square: square, color: color, in: context)
            }
        }
    }

    /// A ring one square thick around a solid middle, which is what a camera looks for.
    private func drawMark(at corner: CGPoint, square: CGFloat, color: GraphicsContext.Shading, in context: GraphicsContext) {
        let whole = CGRect(
            x: corner.x * square, y: corner.y * square, width: Code.markSquares * square, height: Code.markSquares * square
        )
        let ring = whole.insetBy(dx: square * Code.half, dy: square * Code.half)
        context.stroke(Path(roundedRect: ring, cornerRadius: Code.markRadius * square), with: color, lineWidth: square)
        let margin = (Code.markSquares - Code.markMiddle) * Code.half * square
        context.fill(
            Path(roundedRect: whole.insetBy(dx: margin, dy: margin), cornerRadius: Code.markMiddleRadius * square), with: color
        )
    }
}

#Preview {
    InviteView(user: PreviewSamples.user)
}
