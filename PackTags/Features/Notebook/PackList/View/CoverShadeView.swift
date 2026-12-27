import UIKit

final class CoverShadeView: UIView {
    private enum Constants {
        static let opacity: CGFloat = 0.6
        static let fadeHeight: CGFloat = 60
    }

    override static var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        let shade = UIColor.black.withAlphaComponent(Constants.opacity).cgColor
        (layer as? CAGradientLayer)?.colors = [shade, shade, UIColor.clear.cgColor]
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func cover(barHeight: CGFloat, in container: UIView) {
        if superview !== container { container.addSubview(self) }
        let height = barHeight + Constants.fadeHeight
        frame = CGRect(x: 0, y: 0, width: container.bounds.width, height: height)
        (layer as? CAGradientLayer)?.locations = [0, NSNumber(value: barHeight / height), 1]
    }
}
