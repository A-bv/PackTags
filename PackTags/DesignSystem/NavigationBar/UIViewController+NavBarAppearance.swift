import UIKit

extension UIViewController {
    private func setNavBarAppearance(color: UIColor) {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = color
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: UIColor.label]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.label]
        navigationItem.standardAppearance = appearance
        navigationItem.scrollEdgeAppearance = appearance
        navigationItem.compactAppearance = appearance
    }

    func applyThemedNavigationBarStyle() {
        setNavBarAppearance(color: .colorBkgd)
        navigationController?.navigationBar.putShadow()
        navigationController?.navigationBar.tintColor = .customBarTint
    }
}
