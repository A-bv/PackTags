import UIKit

extension UIFont {
    static func rounded(size: CGFloat, weight: UIFont.Weight = .regular, scalingLike textStyle: TextStyle) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        let rounded = system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) }
        return UIFontMetrics(forTextStyle: textStyle).scaledFont(for: rounded ?? system)
    }
}
