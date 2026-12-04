import UIKit

@MainActor
enum FloatingButtonFactory {
    static func createFloatingButton(onView view: UIView) -> UIButton {
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: 30, height: 30))
        
        let gradientLayer = CAGradientLayer()
        gradientLayer.frame = button.bounds
        gradientLayer.colors = [UIColor.customPurple.withAlphaComponent(0.5).cgColor, UIColor.systemBlue.withAlphaComponent(0.7).cgColor]
        gradientLayer.cornerRadius = 15
        gradientLayer.masksToBounds = true
        button.layer.addSublayer(gradientLayer)

        button.layer.cornerRadius = 15
        button.layer.masksToBounds = true
        
        button.accessibilityLabel = "New Theme".localized()

        let image = UIImage(systemName: "plus", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .medium))
        let imageView = UIImageView(image: image)
        imageView.tintColor = UIColor.colorBkgd
        imageView.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(imageView)
        
        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: button.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: button.centerYAnchor)
        ])
        
        view.addSubview(button)
        button.translatesAutoresizingMaskIntoConstraints = false
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            button.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
            button.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -15),
            button.heightAnchor.constraint(equalToConstant: 30),
            button.widthAnchor.constraint(equalToConstant: 30)
        ])
        
        return button
    }
}
