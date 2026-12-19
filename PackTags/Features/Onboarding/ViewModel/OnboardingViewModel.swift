import Foundation

final class OnboardingViewModel {
    struct Page {
        let title: String
        let caption: String
        let illustration: String
    }

    private enum Strings {
        static let next = "Next".localized()
        static let getStarted = "Get Started".localized()
    }

    let pages = [
        Page(
            title: "WELCOME TO PACKTAGS".localized(),
            caption: "The smart notebook for your hashtags".localized(),
            illustration: "intro1"),
        Page(
            title: "UNIQUE PACKS".localized(),
            caption: "Automatically removes duplicates or invalid hashtags".localized(),
            illustration: "intro4"),
        Page(
            title: "ANALYTICS".localized(),
            caption: "Tracks your results for the best strategy".localized(),
            illustration: "intro5")
    ]

    var currentPage = 0

    private var appSettings: any AppSettingsProtocol
    private let navigation: OnboardingNavigation

    init(appSettings: any AppSettingsProtocol, navigation: OnboardingNavigation) {
        self.appSettings = appSettings
        self.navigation = navigation
    }

    var nextPage: Int? {
        pages.indices.contains(currentPage + 1) ? currentPage + 1 : nil
    }

    var buttonTitle: String {
        nextPage == nil ? Strings.getStarted : Strings.next
    }

    func markAsSeen() {
        appSettings.hasSeenOnboarding = true
    }

    func didDismiss() {
        navigation.didFinish()
    }
}
