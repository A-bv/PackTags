import Testing
import UIKit
import SwiftUI
import CoreData
@testable import PackTags

// MARK: - SettingsKey contract

@Suite struct SettingsKeyContractTests {

    @Test func rawValues_matchTheShippedOnDiskContract() {
        #expect(SettingsKey.hasSeenOnboarding == "isNewUser")
        #expect(SettingsKey.tipsAlertShown == "showTipsAlertShown")
        #expect(SettingsKey.instagramUsername == "Instagram Username")
        #expect(SettingsKey.openInstagramAfterCopy == "goInsta")
        #expect(SettingsKey.keepPacksOrder == "Keep Packs Order")
        #expect(SettingsKey.saveAndShuffle == "Save & Shuffle")
        #expect(SettingsKey.setupInfoShown == "setupInfoShown")
        #expect(SettingsKey.pressedFacebookLoginButton == "pressedFBLoginButton")
        #expect(SettingsKey.quantityOfTagsPerPack == "QuantityOfTagsPerPack")
        #expect(SettingsKey.timesLaunched == "numberOfTimesLaunched")
        #expect(SettingsKey.lastVersionPromptedForReview == "lastVersion")
    }

    @Test func seedTrigger_onlyFiresWhenOnboardingWasNeverSeen() {
        let defaults = UserDefaults(suiteName: "SettingsKeyContractTests")!
        defaults.removePersistentDomain(forName: "SettingsKeyContractTests")
        let settings = UserDefaultsAppSettings(defaults: defaults)

        #expect(settings.hasSeenOnboarding == false)

        defaults.set(true, forKey: "isNewUser")
        #expect(settings.hasSeenOnboarding == true)
    }
}

// MARK: - Settings catalog (built by SettingsViewModel)

@Suite @MainActor struct SettingsCatalogTests {

    private final class FakeSettings: AppSettingsProtocol {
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

    private func makeSUT() -> SettingsViewModel {
        SettingsViewModel(
            settings: FakeSettings(),
            navigation: SettingsNavigation(
                replayOnboarding: {},
                openFacebookSetup: {},
                openSetupInfo: {}))
    }

    @Test func catalog_hasFiveSections() {
        #expect(makeSUT().sections().count == 5)
    }

    @Test func firstAccountRow_emitsEditInstagram() {
        let sut = makeSUT()
        var event: SettingsViewModel.ViewEvent?
        sut.onViewEvent = { event = $0 }

        guard case .staticCell(let option) = sut.sections()[0].options[0] else {
            Issue.record("expected a static cell")
            return
        }
        option.handler()

        guard case .editInstagram = event else {
            Issue.record("expected an editInstagram event")
            return
        }
    }

    @Test func switchRow_keepsItsNewStateWhenShownAgain() {
        let sut = makeSUT()
        guard case .switchCell(let option) = sut.sections()[1].options[1] else {
            Issue.record("expected a switch cell")
            return
        }
        option.onToggle(true)

        guard case .switchCell(let shownAgain) = sut.sections()[1].options[1] else { return }
        #expect(shownAgain.isOn)
    }

    @Test func legalSection_opensAWebPagePerRow() {
        let sut = makeSUT()
        var openedCount = 0
        sut.onViewEvent = { if case .openWebPage = $0 { openedCount += 1 } }

        for option in sut.sections()[4].options {
            if case .staticCell(let model) = option { model.handler() }
        }

        #expect(openedCount == 3)
    }
}

// MARK: - SettingsViewModel

@Suite @MainActor struct SettingsViewModelTests {

    private final class FakeSettings: AppSettingsProtocol {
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

    private func navigation() -> SettingsNavigation {
        SettingsNavigation(
            replayOnboarding: {},
            openFacebookSetup: {},
            openSetupInfo: {})
    }

    private func staticHandler(_ vm: SettingsViewModel, section: Int, row: Int) -> (() -> Void)? {
        guard case .staticCell(let model) = vm.sections()[section].options[row] else { return nil }
        return model.handler
    }

    @Test func quantityRow_savesTheChosenQuantityBetweenFiveAndThirty() {
        let settings = FakeSettings()
        settings.tagsPerPack = 10
        let vm = SettingsViewModel(settings: settings, navigation: navigation())
        guard case .stepperCell(let quantity) = vm.sections()[1].options[0] else {
            Issue.record("expected a stepper cell")
            return
        }

        quantity.onChange(11)

        #expect(quantity.value == 10)
        #expect(quantity.range == 5...30)
        #expect(settings.tagsPerPack == 11)
    }

    @Test func sections_leaveOutTheNotebookSettings_whenTheyAreHidden() {
        let vm = SettingsViewModel(settings: FakeSettings(), navigation: navigation())
        let everySection = vm.sections().map(\.title)

        let withoutTheNotebook = vm.sections(hidingTheNotebook: true)

        #expect(withoutTheNotebook.map(\.title) == everySection.filter { $0 != "Hashtags".localized() })
        #expect(withoutTheNotebook[0].options.count == 1)
        guard case .staticCell(let model) = withoutTheNotebook[0].options[0] else {
            Issue.record("expected the Facebook login row")
            return
        }
        #expect(model.title == "Facebook Login".localized())
    }

    @Test func shareRow_emitsShareAppEvent() {
        let vm = SettingsViewModel(settings: FakeSettings(), navigation: navigation())
        var event: SettingsViewModel.ViewEvent?
        vm.onViewEvent = { event = $0 }

        staticHandler(vm, section: 3, row: 1)?()

        if case .shareApp = event {} else {
            Issue.record("expected a shareApp event, got \(String(describing: event))")
        }
    }

    @Test func saveInstagramUsername_trimsWhitespace() {
        let settings = FakeSettings()
        let vm = SettingsViewModel(settings: settings, navigation: navigation())

        vm.saveInstagramUsername("  packtags  ")

        #expect(settings.instagramUsername == "packtags")
    }
}

@Suite struct OnboardingViewModelTests {

    private final class FakeSettings: AppSettingsProtocol {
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

    @Test func markAsSeen_recordsThatOnboardingWasSeen() {
        let settings = FakeSettings()
        let sut = OnboardingViewModel(appSettings: settings, navigation: OnboardingNavigation(didFinish: {}))

        sut.markAsSeen()

        #expect(settings.hasSeenOnboarding)
    }

    @Test func button_goesThroughEveryPageBeforeStarting() {
        let sut = OnboardingViewModel(appSettings: FakeSettings(), navigation: OnboardingNavigation(didFinish: {}))
        #expect(sut.nextPage == 1)
        #expect(sut.buttonTitle == "Next".localized())

        sut.currentPage = sut.pages.count - 1

        #expect(sut.nextPage == nil)
        #expect(sut.buttonTitle == "Get Started".localized())
    }

    @Test @MainActor func voiceOver_readsThePagesOneAtATimeInOrder() {
        let viewModel = OnboardingViewModel(appSettings: FakeSettings(), navigation: OnboardingNavigation(didFinish: {}))
        let screen = OnboardingViewController(viewModel: viewModel)
        screen.loadViewIfNeeded()
        let pages = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))

        let spoken = viewModel.pages.indices.map { page in
            pages.contentOffset.x = 300 * CGFloat(page)
            screen.scrollViewDidScroll(pages)
            return (screen.view.accessibilityElements?.first as? UIView)?.accessibilityLabel
        }

        #expect(spoken == viewModel.pages.map { "\($0.title). \($0.caption)" })
    }

    @Test func didDismiss_tellsTheCoordinatorOnboardingFinished() {
        var finished = false
        let sut = OnboardingViewModel(
            appSettings: FakeSettings(), navigation: OnboardingNavigation(didFinish: { finished = true }))

        sut.didDismiss()

        #expect(finished)
    }
}

@Suite struct SettingsStepperOptionModelTests {

    private let model = SettingsStepperOptionModel(
        title: "Quantity", systemImageName: "number", value: 29, range: 5...30, onChange: { _ in })

    @Test func step_changesTheValueWithinTheRange() {
        #expect(model.value(29, steppedBy: 1) == 30)
        #expect(model.value(6, steppedBy: -1) == 5)
    }

    @Test func step_isRefusedPastEitherEnd() {
        #expect(model.value(30, steppedBy: 1) == nil)
        #expect(model.value(5, steppedBy: -1) == nil)
    }
}

// MARK: - VoiceOver's two-finger Z

@Suite @MainActor struct CloseWithTheVoiceOverGestureTests {

    @Test func theGesture_closesTheSettings() async throws {
        let viewModel = SettingsViewModel(
            settings: UserDefaultsAppSettings(defaults: UserDefaults(suiteName: "CloseWithTheVoiceOverGestureTests")!),
            navigation: SettingsNavigation(replayOnboarding: {}, openFacebookSetup: {}, openSetupInfo: {}))

        try await expectTheGestureToClose(SettingsViewController(viewModel: viewModel))
    }

    @Test func theGesture_closesAnalyticsAndSmartHashtags() async throws {
        try await expectTheGestureToClose(SheetHostingController(rootView: Text("Analytics")))
    }

    private func expectTheGestureToClose(_ sheet: UIViewController) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let screenBehind = UIViewController()
        window.rootViewController = screenBehind
        window.isHidden = false
        sheet.modalPresentationStyle = .overFullScreen
        await withCheckedContinuation { opened in
            screenBehind.present(sheet, animated: false) { opened.resume() }
        }
        try #require(screenBehind.presentedViewController === sheet)

        #expect(sheet.accessibilityPerformEscape())

        await waitUntil { screenBehind.presentedViewController == nil }
        window.isHidden = true
    }
}
