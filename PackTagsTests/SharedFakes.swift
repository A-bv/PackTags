@testable import PackTags

final class FakeClipboard: ClipboardProtocol {
    var string: String?
}

final class FakeSettings: AppSettingsProtocol {
    var hasSeenOnboarding = false
    var tipsAlertShown = false
    var tagsPerPack: Int
    var saveAndShuffle = false
    var keepPacksOrder = false
    var openInstagramAfterCopy = false
    var instagramUsername: String?
    var pressedFacebookLoginButton = false
    var setupInfoShown = false

    init(tagsPerPack: Int = 2) {
        self.tagsPerPack = tagsPerPack
    }
}

extension ThemeEditorNavigation {
    static var ignored: ThemeEditorNavigation { ThemeEditorNavigation(didSave: {}, didCancel: {}) }
}
