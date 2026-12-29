import UIKit

extension UIFont {
    static func rounded(size: CGFloat, weight: UIFont.Weight = .regular, scalingLike textStyle: TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: textStyle).scaledFont(for: roundedWithFixedSize(size, weight: weight))
    }

    static func roundedWithFixedSize(_ size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        return system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
    }
}
