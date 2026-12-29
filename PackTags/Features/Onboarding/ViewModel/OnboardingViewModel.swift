import DeveloperToolsSupport
import Foundation

final class OnboardingViewModel {
    struct Page {
        let title: String
        let caption: String
        let pictureLayers: [ImageResource]
    }

    private enum Strings {
        static let next = "Next".localized()
        static let getStarted = "Get Started".localized()
    }

    let pages = [
        Page(
            title: "Welcome to PackTags".localized(),
            caption: "The smart notebook for your hashtags".localized(),
            pictureLayers: [.hashtagGround, .hashtagSign, .hashtagPerson]),
        Page(
            title: "Unique packs".localized(),
            caption: "Automatically removes duplicates or invalid hashtags".localized(),
            pictureLayers: [.packsClosedBox, .packsOpenBox, .packsPerson]),
        Page(
            title: "Analytics".localized(),
            caption: "Tracks your results for the best strategy".localized(),
            pictureLayers: [.resultsBackdrop, .resultsBars, .resultsTrend, .resultsPerson])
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
