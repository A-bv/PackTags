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
        let viewModel = OnboardingViewModel(appSettings: appSettings, navigation: makeOnboardingNavigation())
        let viewController = OnboardingViewController(viewModel: viewModel)
        viewController.modalPresentationStyle = .fullScreen
        navigationController.present(viewController, animated: true)
    }

    func makeOnboardingNavigation() -> OnboardingNavigation {
        OnboardingNavigation(didFinish: { [weak self] in self?.onFinish?() })
    }
}
