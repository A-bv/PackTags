import UIKit
import ConnectedInsights
import FBSDKCoreKit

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
        UITableView.appearance().tintColor = color
        UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = popUpButtonColor
        UITextField.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = color
    }

    private var popUpButtonColor: UIColor {
        if #available(iOS 26, *) { return .brandAccent }
        return .brandAccentForeground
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
