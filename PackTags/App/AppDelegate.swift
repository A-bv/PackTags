import UIKit
import ConnectedInsights
import FBSDKCoreKit
import NeumorphicUIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    private let metricsReporter = MetricsReporter()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        if !UserDefaultsAppSettings().hasSeenOnboarding { seedData() }
        #if DEBUG
        prepareForUITests()
        #endif

        configureNeumorphicTheme()
        setupAppearance()
        metricsReporter.start()

        startFacebook(application, launchOptions: launchOptions)

        return true
    }

    #if DEBUG
    private func prepareForUITests() {
        guard ProcessInfo.processInfo.arguments.contains("-uitests") else { return }
        seedData()
        UserDefaultsAppSettings().hasSeenOnboarding = true
    }
    #endif

    // MARK: - Facebook
    private func startFacebook(
        _ application: UIApplication,
        launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) {
        Settings.shared.graphAPIVersion = ConnectedInsightsConfiguration.production.graphAPIVersion
        ApplicationDelegate.shared.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    // MARK: - Style
    private func setupAppearance() {
        let color = UIColor.brandAccentForeground
        UITextView.appearance().tintColor = color
        UITextField.appearance().tintColor = color
        UISearchBar.appearance().tintColor = color
        UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = color
        UITableView.appearance().tintColor = color
    }

    // MARK: - Theme
    private func configureNeumorphicTheme() {
        Neumorphism.configure(NeumorphicColors(
            surface: .colorBkgd,
            darkShadow: .shadowColor,
            lightShadow: .lightShadowColor,
            bottom: .bottomColor))
    }
    
    // MARK: - UISceneSession Lifecycle
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        return UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role)
    }

}
