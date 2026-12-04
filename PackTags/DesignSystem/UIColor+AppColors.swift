import UIKit

extension UIColor {
    static let shadowColor = asset("shadowColor", fallback: .black)
    static let lightShadowColor = asset("lightShadow", fallback: .white)
    static let bottomColor = asset("bottomFill", fallback: .systemBackground)
    static let tagBadgeBlue = asset("tagBadge", fallback: .systemBlue)
    static let customTextColor = asset("customTextColor", fallback: .label)
    static let customBarTint = asset("barTint", fallback: .tintColor)

    private static func asset(_ name: String, fallback: UIColor) -> UIColor {
        guard let color = UIColor(named: name) else {
            assertionFailure("Missing color asset: \(name)")
            return fallback
        }
        return color
    }
}
