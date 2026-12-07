import Foundation

final class OnboardingViewModel {
    private var appSettings: any AppSettingsProtocol
    private let navigation: OnboardingNavigation

    init(appSettings: any AppSettingsProtocol, navigation: OnboardingNavigation) {
        self.appSettings = appSettings
        self.navigation = navigation
    }

    func markAsSeen() {
        appSettings.hasSeenOnboarding = true
    }

    func didDismiss() {
        navigation.didFinish()
    }
}
