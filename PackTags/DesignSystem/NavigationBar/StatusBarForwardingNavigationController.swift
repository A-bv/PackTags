import UIKit

final class StatusBarForwardingNavigationController: UINavigationController {
    override var childForStatusBarStyle: UIViewController? {
        viewControllers.last
    }
}
