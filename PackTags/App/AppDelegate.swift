import UIKit
import SwiftUI
import FBSDKCoreKit
import NeumorphicUIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?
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

        ApplicationDelegate.shared.application(application, didFinishLaunchingWithOptions: launchOptions)

        return true
    }
    
    // MARK: - Fb login
    func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        ApplicationDelegate.shared.application(
            app,
            open: url,
            sourceApplication: options[UIApplication.OpenURLOptionsKey.sourceApplication] as? String,
            annotation: options[UIApplication.OpenURLOptionsKey.annotation])
    }

    #if DEBUG
    private func prepareForUITests() {
        guard ProcessInfo.processInfo.arguments.contains("-uitests") else { return }
        seedData()
        UserDefaultsAppSettings().hasSeenOnboarding = true
    }
    #endif

    // MARK: - Style
    private func setupAppearance() {
        let color = UIColor.customPurple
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
