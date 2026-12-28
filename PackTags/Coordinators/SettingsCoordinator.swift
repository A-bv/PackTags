import UIKit

@MainActor
final class SettingsCoordinator: CoordinatorProtocol {
    let navigationController: UINavigationController
    private let dependencies: AppDependencies
    private var onboardingCoordinator: OnboardingCoordinator?
    private weak var settingsScreen: UIViewController?

    init(navigationController: UINavigationController, dependencies: AppDependencies) {
        self.navigationController = navigationController
        self.dependencies = dependencies
    }

    func start() {
        let viewModel = SettingsViewModel(settings: dependencies.appSettings, navigation: makeSettingsNavigation())
        let viewController = SettingsViewController(viewModel: viewModel)
        viewController.modalPresentationStyle = .overFullScreen
        viewController.modalTransitionStyle = .coverVertical
        settingsScreen = viewController
        navigationController.present(viewController, animated: true)
    }

    func makeSettingsNavigation() -> SettingsNavigation {
        SettingsNavigation(
            replayOnboarding: { [weak self] in self?.replayOnboarding() },
            openFacebookSetup: { [weak self] in self?.presentConnectedInsights(.setup) },
            openSetupInfo: { [weak self] in self?.presentConnectedInsights(.setupInfo) }
        )
    }

    private func replayOnboarding() {
        guard let settingsScreen else { return }
        dependencies.appSettings.hasSeenOnboarding = false
        let onboarding = OnboardingCoordinator(appSettings: dependencies.appSettings)
        onboarding.onFinish = { [weak self] in self?.onboardingCoordinator = nil }
        onboardingCoordinator = onboarding
        onboarding.start(from: settingsScreen)
    }

    private func presentConnectedInsights(_ destination: ConnectedInsightsDestination) {
        guard let settingsScreen else { return }
        dependencies.connectedInsights.open(destination, from: settingsScreen)
    }
}
