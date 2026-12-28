import UIKit

@MainActor
final class OnboardingCoordinator {
    private let appSettings: any AppSettingsProtocol

    var onFinish: (() -> Void)?

    init(appSettings: any AppSettingsProtocol) {
        self.appSettings = appSettings
    }

    func start(from presenter: UIViewController) {
        let viewModel = OnboardingViewModel(appSettings: appSettings, navigation: makeOnboardingNavigation())
        let viewController = OnboardingViewController(viewModel: viewModel)
        viewController.modalPresentationStyle = .fullScreen
        presenter.present(viewController, animated: true)
    }

    func makeOnboardingNavigation() -> OnboardingNavigation {
        OnboardingNavigation(didFinish: { [weak self] in self?.onFinish?() })
    }
}
