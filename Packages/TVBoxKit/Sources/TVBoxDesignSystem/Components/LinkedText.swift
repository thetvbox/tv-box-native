import SwiftUI
import UIKit

/// A short footnote with links inside it, drawn by iOS's own text view so each link is its own element to VoiceOver and to UI
/// tests on every supported iOS; a tap on one goes to `open` instead of Safari.
public struct LinkedText: UIViewRepresentable {
    private let text: AttributedString
    private let open: (URL) -> Void

    public init(_ text: AttributedString, open: @escaping (URL) -> Void) {
        self.text = text
        self.open = open
    }

    public func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.adjustsFontForContentSizeCategory = true
        view.delegate = context.coordinator
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    public func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.open = open
        view.tintColor = UIColor(Palette.accent)
        view.attributedText = styled
    }

    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let width = proposal.width ?? .greatestFiniteMagnitude
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: proposal.width ?? fitted.width, height: fitted.height)
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(open: open)
    }

    /// The footnote's words centred in the secondary grey, as a SwiftUI footnote would be, its links in the accent.
    private var styled: NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let styled = NSMutableAttributedString(text)
        styled.addAttributes(
            [
                .font: UIFont.preferredFont(forTextStyle: .footnote),
                .foregroundColor: UIColor(Palette.secondaryText),
                .paragraphStyle: paragraph
            ],
            range: NSRange(location: 0, length: styled.length)
        )
        return styled
    }

    /// Hands a tapped link to `open`, leaving any other text item, such as a long press on words, to iOS.
    public final class Coordinator: NSObject, UITextViewDelegate {
        var open: (URL) -> Void

        init(open: @escaping (URL) -> Void) {
            self.open = open
        }

        public func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
            guard case .link(let url) = textItem.content else { return defaultAction }
            return UIAction { [open] _ in open(url) }
        }
    }
}

#Preview {
    var link = AttributedString("Privacy Policy")
    link.link = URL(string: "https://example.com/privacy")
    return LinkedText(AttributedString("By continuing, you agree to the ") + link + AttributedString(".")) { _ in }
        .padding()
}
