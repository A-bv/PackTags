import Testing
import UIKit
import SwiftUI
import CoreData
@testable import PackTags

// MARK: - Test double

private final class SpyNavigationController: UINavigationController {
    private(set) var pushedVC: UIViewController?
    private(set) var presentedVC: UIViewController?
    private(set) var setRootVC: UIViewController?

    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        pushedVC = viewController
    }

    override func present(_ viewControllerToPresent: UIViewController, animated flag: Bool, completion: (() -> Void)? = nil) {
        presentedVC = viewControllerToPresent
    }

    override func setViewControllers(_ viewControllers: [UIViewController], animated: Bool) {
        setRootVC = viewControllers.first
    }
}

private final class SpyConnectedInsightsCoordinator: ConnectedInsightsProtocol {
    private(set) var openedDestination: ConnectedInsightsDestination?
    private(set) var presenter: UIViewController?
    private(set) var onClose: (() -> Void)?

    func open(_ destination: ConnectedInsightsDestination, from presenter: UIViewController, onClose: @escaping () -> Void) {
        openedDestination = destination
        self.presenter = presenter
        self.onClose = onClose
    }
}

@MainActor
private final class SpyThemeEditorFactory {
    private(set) var capturedThemes: [Theme?] = []
    private(set) var capturedNavigations: [ThemeEditorNavigation] = []
    private let repository: any ThemeRepositoryProtocol
    private let settings: any AppSettingsProtocol

    init(repository: any ThemeRepositoryProtocol, settings: any AppSettingsProtocol) {
        self.repository = repository
        self.settings = settings
    }

    func make(_ theme: Theme?, navigation: ThemeEditorNavigation) -> ThemeEditorViewController {
        capturedThemes.append(theme)
        capturedNavigations.append(navigation)
        return ThemeEditorViewController(viewModel: ThemeEditorViewModel(
            theme: theme, repository: repository, settings: settings, navigation: navigation))
    }
}

private final class FakeAppSettings: AppSettingsProtocol {
    var hasSeenOnboarding = false
    var tipsAlertShown = false
    var tagsPerPack = 30
    var saveAndShuffle = false
    var keepPacksOrder = false
    var openInstagramAfterCopy = false
    var instagramUsername: String?
    var pressedFacebookLoginButton = false
    var setupInfoShown = false
}

private final class FakeThemeRepository: ThemeRepositoryProtocol {
    private(set) var didSave = false
    var stored: [Theme] = []

    func fetchAll() -> [Theme] { stored }
    func theme(withID id: ThemeID) -> Theme? { stored.first { $0.id == id } }

    @discardableResult
    func add(name: String?, content: String?, image: Data?, thumbnail: Data?) -> Theme {
        let theme = makeTheme(named: name)
        stored.append(theme)
        return theme
    }

    func coverImage(of theme: Theme) -> Data? { nil }

    func update(_ theme: Theme, newCoverImage: Data?) {
        didSave = true
        if let index = stored.firstIndex(where: { $0.id == theme.id }) { stored[index] = theme }
    }

    func delete(_ theme: Theme) { stored.removeAll { $0.id == theme.id } }
    func reorder(_ orderedThemes: [Theme]) { stored = orderedThemes }
    func tagsAlreadyStored(tags: [String]) -> [String] { [] }
}

// MARK: - Helpers

private func makeTheme(named name: String? = nil) -> Theme {
    Theme(
        id: ThemeID(rawValue: URL(string: "packtags://theme/\(UUID().uuidString)")!),
        name: name,
        content: nil,
        thumbnail: nil,
        orderIndex: 0)
}

// MARK: - AppCoordinator

@Suite @MainActor struct AppCoordinatorTests {

    @Test func start_setsThemeListAsRootAndWiresItsNavigation() {
        let sut = AppCoordinator(window: UIWindow())
        sut.start()
        let root = sut.navigationController.viewControllers.first as? ThemeListViewController
        #expect(root != nil)
        #expect(root?.onViewDidAppear != nil)
    }

    @Test func start_setsNavigationControllerAsWindowRootVC() {
        let window = UIWindow()
        let sut = AppCoordinator(window: window)
        sut.start()
        #expect(window.rootViewController === sut.navigationController)
    }
}

// MARK: - NotebookCoordinator

@Suite @MainActor struct NotebookCoordinatorTests {

    private func makeSUT(
        themes: [Theme] = [],
        connectedInsights: ConnectedInsightsProtocol? = nil,
        reviewPrompt: ReviewPromptPolicy = ReviewPromptPolicy(store: FakeReviewPromptStore(), presentReview: { false })
        // swiftlint:disable:next large_tuple
    ) -> (sut: NotebookCoordinator, nav: SpyNavigationController, editorFactory: SpyThemeEditorFactory) {
        let nav = SpyNavigationController()
        let repository = FakeThemeRepository()
        repository.stored = themes
        let settings = FakeAppSettings()
        let dependencies = AppDependencies(
            persistence: PersistenceController(inMemory: true),
            themeRepository: repository,
            appSettings: settings,
            connectedInsights: connectedInsights ?? SpyConnectedInsightsCoordinator(),
            reviewPrompt: reviewPrompt)
        let editorFactory = SpyThemeEditorFactory(repository: repository, settings: settings)
        let sut = NotebookCoordinator(
            navigationController: nav,
            dependencies: dependencies,
            makeThemeEditor: editorFactory.make)
        return (sut, nav, editorFactory)
    }

    private func startedRoot(
        _ sut: NotebookCoordinator, _ nav: SpyNavigationController
    ) throws -> ThemeListViewController {
        sut.start()
        return try #require(nav.setRootVC as? ThemeListViewController)
    }

    // MARK: start

    @Test func start_setsThemeTableVCAsRoot() {
        let (sut, nav, _) = makeSUT()
        sut.start()
        #expect(nav.setRootVC is ThemeListViewController)
    }

    @Test func start_wiresThemeListNavigation() {
        let (sut, nav, _) = makeSUT()
        sut.start()
        let vc = nav.setRootVC as? ThemeListViewController
        #expect(vc?.onViewDidAppear != nil)
    }

    // MARK: Routing (the coordinator's navigation callbacks → destinations)

    @Test func selectTheme_pushesPackListForThatTheme() {
        let theme = makeTheme(named: "Travel")
        let (sut, nav, _) = makeSUT(themes: [theme])

        sut.makeThemeListNavigation().selectTheme(theme)

        let pushed = nav.pushedVC as? PackListViewController
        pushed?.loadViewIfNeeded()
        #expect(pushed?.title == "Travel")
    }

    @Test func createTheme_presentsANewEditor() {
        let (sut, nav, editorFactory) = makeSUT()

        sut.makeThemeListNavigation().createTheme {}

        #expect(editorFactory.capturedThemes.count == 1)
        #expect(editorFactory.capturedThemes.first! == nil)
        #expect(nav.presentedVC is UINavigationController)
    }

    @Test func openSettings_presentsSettings() {
        let (sut, nav, _) = makeSUT()

        sut.makeThemeListNavigation().openSettings()

        #expect(nav.presentedVC is SettingsViewController)
    }

    @Test func openAnalytics_routesToConnectedInsights() {
        let connectedInsights = SpyConnectedInsightsCoordinator()
        let (sut, nav, _) = makeSUT(connectedInsights: connectedInsights)

        sut.makeThemeListNavigation().openAnalytics()

        #expect(connectedInsights.openedDestination == .analytics)
        #expect(connectedInsights.presenter === nav)
    }

    @Test func openSmartG_routesToConnectedInsights() {
        let connectedInsights = SpyConnectedInsightsCoordinator()
        let (sut, nav, _) = makeSUT(connectedInsights: connectedInsights)

        var closed = false
        sut.makeThemeListNavigation().openSmartG { closed = true }
        connectedInsights.onClose?()

        #expect(connectedInsights.openedDestination == .smartG)
        #expect(connectedInsights.presenter === nav)
        #expect(closed)
    }

    // MARK: Editing a theme (from the pack list)

    @Test func editingTheme_presentsTheEditorForThatTheme() {
        let theme = makeTheme(named: "Travel")
        let (sut, nav, editorFactory) = makeSUT(themes: [theme])

        sut.makePackListNavigation().editTheme(theme, nil) { _ in }

        #expect(editorFactory.capturedThemes.last! == theme)
        let editor = (nav.presentedVC as? UINavigationController)?.topViewController as? ThemeEditorViewController
        #expect(editor?.packToHighlight == nil)
    }

    @Test func editorOverTheCover_choosesItsOwnClockColor() {
        let theme = makeTheme(named: "Travel")
        let (sut, nav, _) = makeSUT(themes: [theme])

        sut.makePackListNavigation().editTheme(theme, nil) { _ in }

        #expect(nav.presentedVC?.modalPresentationCapturesStatusBarAppearance == true)
    }

    @Test func editingPackFromSwipe_highlightsThatPack() {
        let theme = makeTheme(named: "Travel")
        let (sut, nav, _) = makeSUT(themes: [theme])

        sut.makePackListNavigation().editTheme(theme, "#travel") { _ in }

        let editor = (nav.presentedVC as? UINavigationController)?.topViewController as? ThemeEditorViewController
        #expect(editor?.packToHighlight == "#travel")
    }

    @Test func savingTheEditedTheme_asksTheInjectedPolicyForAReview() {
        let theme = makeTheme(named: "Travel")
        let store = FakeReviewPromptStore()
        store.launchCount = 8
        var reviewRequests = 0
        let policy = ReviewPromptPolicy(store: store, presentReview: { reviewRequests += 1; return true })
        let (sut, _, editorFactory) = makeSUT(themes: [theme], reviewPrompt: policy)
        sut.makePackListNavigation().editTheme(theme, nil) { _ in }

        editorFactory.capturedNavigations.last?.didSave()

        #expect(reviewRequests == 1)
    }

    @Test func savingTheEditedTheme_tellsThePackListTheEditorClosedAfterASave() {
        let theme = makeTheme(named: "Travel")
        let (sut, _, editorFactory) = makeSUT(themes: [theme])
        var closedAfterSave: Bool?
        sut.makePackListNavigation().editTheme(theme, nil) { saved in closedAfterSave = saved }

        editorFactory.capturedNavigations.last?.didSave()

        #expect(closedAfterSave == true)
    }

    // MARK: Onboarding (first appearance)

    @Test func firstAppearance_presentsOnboardingFullScreen() throws {
        let (sut, nav, _) = makeSUT()
        let root = try startedRoot(sut, nav)

        root.onViewDidAppear?()

        #expect(nav.presentedVC is OnboardingViewController)
        #expect(nav.presentedVC?.modalPresentationStyle == .fullScreen)
    }

    @Test func dismissingOnboarding_presentsTheFirstTimeTipsAlert() throws {
        let (sut, nav, _) = makeSUT()
        let root = try startedRoot(sut, nav)
        root.onViewDidAppear?()

        sut.onboardingCoordinator?.makeOnboardingNavigation().didFinish()

        #expect(nav.presentedVC is UIAlertController)
    }
}

// MARK: - SettingsCoordinator

@Suite @MainActor struct SettingsCoordinatorTests {

    private func makeSUT(
        connectedInsights: ConnectedInsightsProtocol? = nil
    ) -> (sut: SettingsCoordinator, nav: SpyNavigationController) {
        let nav = SpyNavigationController()
        let dependencies = AppDependencies(
            persistence: PersistenceController(inMemory: true),
            themeRepository: FakeThemeRepository(),
            appSettings: FakeAppSettings(),
            connectedInsights: connectedInsights ?? SpyConnectedInsightsCoordinator(),
            reviewPrompt: ReviewPromptPolicy(store: FakeReviewPromptStore(), presentReview: { false }))
        return (SettingsCoordinator(navigationController: nav, dependencies: dependencies), nav)
    }

    @Test func start_presentsSettings() {
        let (sut, nav) = makeSUT()
        sut.start()
        #expect(nav.presentedVC is SettingsViewController)
    }

    @Test func facebookSetup_routesToConnectedInsights() {
        let connectedInsights = SpyConnectedInsightsCoordinator()
        let (sut, nav) = makeSUT(connectedInsights: connectedInsights)
        sut.start()
        sut.makeSettingsNavigation().openFacebookSetup()
        #expect(connectedInsights.openedDestination == .setup)
        #expect(connectedInsights.presenter === nav.presentedVC)
    }

    @Test func setupInfo_routesToConnectedInsights() {
        let connectedInsights = SpyConnectedInsightsCoordinator()
        let (sut, nav) = makeSUT(connectedInsights: connectedInsights)
        sut.start()
        sut.makeSettingsNavigation().openSetupInfo()
        #expect(connectedInsights.openedDestination == .setupInfo)
        #expect(connectedInsights.presenter === nav.presentedVC)
    }
}

// MARK: - FacebookLoginCoordinator

@Suite @MainActor struct FacebookLoginCoordinatorTests {

    @Test func showInfo_recordsThatTheSetupInfoWasShown() {
        let settings = FakeAppSettings()
        let sut = FacebookLoginCoordinator(gateway: UnavailableConnectedInsightsGateway(), settings: settings)

        sut.showInfo(from: UIViewController())

        #expect(settings.setupInfoShown)
    }
}

// MARK: - AlertPresenter

@Suite @MainActor struct AlertPresenterTests {

    @Test func theHintOfATextPopUp_canBeReadOverItsGrayField() throws {
        let presenter = SpyNavigationController()
        AlertPresenter.showTextInputAlert(
            from: presenter, title: "Rename Food", placeholder: "Enter New Name") { _ in }

        let alert = try #require(presenter.presentedVC as? UIAlertController)
        let hint = try #require(alert.textFields?.first?.attributedPlaceholder)
        let color = try #require(hint.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? UIColor)

        #expect(hint.string == "Enter New Name")
        #expect(contrast(of: color, overGray: 0.77, in: .light) >= 4.5)
        #expect(contrast(of: color, overGray: 0.21, in: .dark) >= 4.5)
    }

    @Test func thePopUpsThatDelete_avoidThePaleRedOfIOS() throws {
        let presenter = SpyNavigationController()

        AlertPresenter.showDiscardChanges(from: presenter) {}
        let discardPopUp = try #require(presenter.presentedVC as? UIAlertController)
        AlertPresenter.showStoreLoadError(from: presenter) {}
        let resetPopUp = try #require(presenter.presentedVC as? UIAlertController)

        #expect(discardPopUp.actions.map(\.style) == [.cancel, .default])
        #expect(resetPopUp.actions.map(\.style) == [.cancel, .default])
    }

    @Test func popUps_sayEverythingInTheirTitle_becauseTheGrayMessageOfIOSIsTooPale() throws {
        let presenter = SpyNavigationController()
        let popUps: [() -> Void] = [
            { AlertPresenter.showDiscardChanges(from: presenter) {} },
            { AlertPresenter.showStoreLoadError(from: presenter) {} },
            { AlertPresenter.showStoreResetConfirmation(from: presenter) },
            { AlertPresenter.showFirstTimeTipsAlert(from: presenter) },
            { AlertPresenter.showMessage(from: presenter, title: "No text found") },
            { AlertPresenter.showTextInputAlert(from: presenter, title: "Name", placeholder: "Enter Name") { _ in } }
        ]

        for present in popUps {
            present()
            let popUp = try #require(presenter.presentedVC as? UIAlertController)
            #expect(popUp.title?.isEmpty == false)
            #expect(popUp.message == nil)
        }
    }

    @Test func popUpsWithTwoChoices_highlightTheSafeOrExpectedOne() throws {
        let presenter = SpyNavigationController()
        let popUps: [(present: () -> Void, highlighted: String)] = [
            ({ AlertPresenter.showDiscardChanges(from: presenter) {} }, "Keep editing"),
            ({ AlertPresenter.showStoreLoadError(from: presenter) {} }, "Cancel"),
            ({ AlertPresenter.showFirstTimeTipsAlert(from: presenter) }, "Let's go!"),
            ({ AlertPresenter.showTextInputAlert(from: presenter, title: "Name", placeholder: "Enter Name") { _ in } }, "Done")
        ]

        for popUp in popUps {
            popUp.present()
            let alert = try #require(presenter.presentedVC as? UIAlertController)
            #expect(alert.preferredAction?.title == popUp.highlighted.localized())
        }
    }

    @Test func aPopUpWithOneButton_highlightsNothing() throws {
        let presenter = SpyNavigationController()

        AlertPresenter.showMessage(from: presenter, title: "No text found")

        let alert = try #require(presenter.presentedVC as? UIAlertController)
        #expect(alert.preferredAction == nil)
    }

    private func contrast(of color: UIColor, overGray background: CGFloat, in style: UIUserInterfaceStyle) -> CGFloat {
        var white: CGFloat = 0
        var alpha: CGFloat = 0
        color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getWhite(&white, alpha: &alpha)
        let luminances = [white * alpha + background * (1 - alpha), background].map(luminance(ofGray:)).sorted()
        return (luminances[1] + 0.05) / (luminances[0] + 0.05)
    }

    private func luminance(ofGray gray: CGFloat) -> CGFloat {
        gray <= 0.04045 ? gray / 12.92 : pow((gray + 0.055) / 1.055, 2.4)
    }
}
