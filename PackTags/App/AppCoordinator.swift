import UIKit
import ConnectedInsights

@MainActor
final class AppCoordinator: CoordinatorProtocol {
    private var notebookCoordinator: NotebookCoordinator?
    let navigationController: UINavigationController
    private let window: UIWindow
    private let dependencies: AppDependencies

    init(window: UIWindow) {
        self.window = window
        self.navigationController = StatusBarForwardingNavigationController()
        let persistence = PersistenceController()
        let smartTagsPersistence = PersistenceController(modelName: "SmartTags", rebuildsAnUnreadableStore: true)
        let appSettings = UserDefaultsAppSettings()
        let themeRepository = CoreDataThemeRepository(context: persistence.viewContext)
        self.dependencies = AppDependencies(
            persistence: persistence,
            themeRepository: themeRepository,
            appSettings: appSettings,
            connectedInsights: ConnectedInsightsCoordinator(
                settings: appSettings,
                gateway: Self.makeInsightsGateway(),
                hashtagRepository: CoreDataHashtagRepository(context: smartTagsPersistence.viewContext),
                themeRepository: themeRepository),
            reviewPrompt: ReviewPromptPolicy(store: ReviewPromptStore())
        )
    }

    private static func makeInsightsGateway() -> any ConnectedInsightsGatewayProtocol {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uitests") { return DemoConnectedInsightsGateway() }
        #endif
        return ConnectedInsightsGateway(tokenProvider: FacebookAccessTokenProvider())
    }

    func saveChanges() {
        dependencies.persistence.saveIfNeeded()
    }

    func start() {
        dependencies.reviewPrompt.registerLaunch()
        window.rootViewController = navigationController

        let coordinator = NotebookCoordinator(navigationController: navigationController, dependencies: dependencies)
        notebookCoordinator = coordinator
        coordinator.start()

        if dependencies.persistence.loadError != nil {
            presentStoreLoadError()
        }
    }

    private func presentStoreLoadError() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            AlertPresenter.showStoreLoadError(from: self.navigationController) { [weak self] in
                guard let self else { return }
                self.dependencies.persistence.resetStore()
                guard self.dependencies.persistence.loadError == nil else { return self.presentStoreLoadError() }
                AlertPresenter.showStoreResetConfirmation(from: self.navigationController)
            }
        }
    }
}
