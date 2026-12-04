import UIKit

@MainActor
final class OnboardingCoordinator: CoordinatorProtocol {
    let navigationController: UINavigationController
    private let appSettings: any AppSettingsProtocol

    var onFinish: (() -> Void)?

    init(navigationController: UINavigationController, appSettings: any AppSettingsProtocol) {
        self.navigationController = navigationController
        self.appSettings = appSettings
    }

    func start() {
        let viewController = OnboardingViewController(appSettings: appSettings)
        viewController.modalPresentationStyle = .fullScreen
        viewController.onDismiss = { [weak self] in self?.onFinish?() }
        navigationController.present(viewController, animated: true)
    }
}
