import UIKit
import SwiftUI

@MainActor
final class NotebookCoordinator: CoordinatorProtocol {
    let navigationController: UINavigationController
    let dependencies: AppDependencies

    private var settingsCoordinator: SettingsCoordinator?
    private(set) var onboardingCoordinator: OnboardingCoordinator?

    private let makeThemeEditor: (Theme?, ThemeEditorNavigation) -> ThemeEditorViewController

    init(
        navigationController: UINavigationController,
        dependencies: AppDependencies,
        makeThemeEditor: ((Theme?, ThemeEditorNavigation) -> ThemeEditorViewController)? = nil
    ) {
        self.navigationController = navigationController
        self.dependencies = dependencies
        self.makeThemeEditor = makeThemeEditor ?? { theme, navigation in
            ThemeEditorViewController(viewModel: ThemeEditorViewModel(
                theme: theme,
                repository: dependencies.themeRepository,
                settings: dependencies.appSettings,
                navigation: navigation))
        }
    }

    func start() {
        showThemeList()
    }

    func makeThemeListNavigation() -> ThemeListNavigation {
        ThemeListNavigation(
            selectTheme: { [weak self] theme in self?.showPackList(for: theme) },
            createTheme: { [weak self] onCreated in self?.showNewThemeEditor(onSave: onCreated) },
            openSettings: { [weak self] in self?.showSettings() },
            openAnalytics: { [weak self] in self?.showAnalytics() },
            openSmartG: { [weak self] onClose in self?.showSmartG(onClose: onClose) }
        )
    }

    private func showThemeList() {
        let navigation = makeThemeListNavigation()
        let viewModel = ThemeListViewModel(
            repository: dependencies.themeRepository,
            settings: dependencies.appSettings,
            navigation: navigation)

        let viewController = ThemeListViewController(viewModel: viewModel)
        viewController.onViewDidAppear = { [weak self, weak viewModel] in
            guard let self, let viewModel, viewModel.shouldShowOnboarding else { return }
            self.startOnboarding { [weak self, weak viewModel] in
                guard let self, let viewModel, viewModel.consumeFirstTimeTipsAlert() else { return }
                AlertPresenter.showFirstTimeTipsAlert(from: self.navigationController)
            }
        }
        navigationController.setViewControllers([viewController], animated: false)
    }

    // MARK: - From ThemeList

    private func showPackList(for theme: Theme) {
        let viewModel = PackListViewModel(
            theme: theme,
            repository: dependencies.themeRepository,
            settings: dependencies.appSettings,
            clipboard: UIPasteboard.general,
            navigation: makePackListNavigation())
        let viewController = PackListViewController(
            style: .plain,
            viewModel: viewModel)
        navigationController.pushViewController(viewController, animated: true)
    }

    private func showNewThemeEditor(onSave: @escaping () -> Void) {
        let viewController = makeThemeEditor(nil, ThemeEditorNavigation(didSave: onSave, didCancel: {}))
        presentInNavController(viewController, transition: .coverVertical)
    }

    private func startOnboarding(onFinish: @escaping () -> Void) {
        let onboarding = OnboardingCoordinator(
            navigationController: navigationController,
            appSettings: dependencies.appSettings)
        onboarding.onFinish = { [weak self] in
            self?.onboardingCoordinator = nil
            onFinish()
        }
        onboardingCoordinator = onboarding
        onboarding.start()
    }

    private func showSettings() {
        let coordinator = SettingsCoordinator(
            navigationController: navigationController,
            dependencies: dependencies)
        settingsCoordinator = coordinator
        coordinator.start()
    }

    private func showAnalytics() {
        presentConnectedInsights(.analytics)
    }

    private func showSmartG(onClose: @escaping () -> Void) {
        dependencies.connectedInsights.open(.smartG, from: navigationController, onClose: onClose)
    }

    // MARK: - From PackListViewController

    func makePackListNavigation() -> PackListNavigation {
        PackListNavigation(editTheme: { [weak self] theme, pack, onClose in
            self?.showThemeEditor(
                for: theme,
                fromSwipe: pack != nil,
                chosenPack: pack ?? "",
                onSave: { onClose(true) },
                onCancel: { onClose(false) })
        })
    }

    private func showThemeEditor(
        for theme: Theme,
        fromSwipe: Bool,
        chosenPack: String,
        onSave: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        let navigation = ThemeEditorNavigation(
            didSave: { [weak self] in
                onSave()
                self?.dependencies.reviewPrompt.promptIfEarned()
            },
            didCancel: onCancel)
        let viewController = makeThemeEditor(theme, navigation)
        if fromSwipe {
            viewController.packToHighlight = chosenPack
        }
        presentInNavController(viewController, transition: .crossDissolve)
    }

    // MARK: - Private

    private func presentInNavController(_ viewController: ThemeEditorViewController, transition: UIModalTransitionStyle) {
        let nc = UINavigationController(rootViewController: viewController)
        nc.modalPresentationStyle = .overFullScreen
        nc.modalPresentationCapturesStatusBarAppearance = true
        nc.modalTransitionStyle = transition
        navigationController.present(nc, animated: true)
    }

    private func presentConnectedInsights(_ destination: ConnectedInsightsDestination) {
        dependencies.connectedInsights.open(destination, from: navigationController)
    }
}
