import UIKit

final class WholeLinesView: UIView {
    private let background: UIView
    private let textView: UITextView

    var verticalMargin: CGFloat = 0 {
        didSet { setNeedsLayout() }
    }

    var keepsLinesWhole = true {
        didSet { setNeedsLayout() }
    }

    private var lines: WholeLines {
        WholeLines(lineHeight: keepsLinesWhole ? textView.font?.lineHeight ?? 0 : 0)
    }

    init(textView: UITextView, background: UIView) {
        self.textView = textView
        self.background = background
        super.init(frame: .zero)
        for subview in [background, textView] {
            subview.translatesAutoresizingMaskIntoConstraints = true
            subview.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(subview)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let textHeight = lines.height(fitting: bounds.height - 2 * verticalMargin)
        textView.frame = CGRect(x: 0, y: verticalMargin, width: bounds.width, height: textHeight)
        background.frame = CGRect(x: 0, y: 0, width: bounds.width, height: textHeight + 2 * verticalMargin)
    }

    func offset(nearest offset: CGFloat) -> CGFloat {
        lines.offset(nearest: offset)
    }

    func keepVoiceOverInTheText(_ isKept: Bool) {
        accessibilityViewIsModal = isKept
        UIAccessibility.post(notification: .layoutChanged, argument: nil)
    }

    func alignTheText() {
        textView.contentOffset.y = offset(nearest: textView.contentOffset.y)
    }
}

struct WholeLines {
    let lineHeight: CGFloat

    func height(fitting availableHeight: CGFloat) -> CGFloat {
        guard lineHeight > 0 else { return max(0, availableHeight) }
        return max(1, (availableHeight / lineHeight).rounded(.down)) * lineHeight
    }

    func offset(nearest offset: CGFloat) -> CGFloat {
        guard lineHeight > 0 else { return offset }
        return max(0, (offset / lineHeight).rounded()) * lineHeight
    }
}
