import XCTest

final class PackTagsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchedApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uitests", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    @MainActor
    func testThemeListHasNoAccessibilityIssues() throws {
        try launchedApp().performAccessibilityAudit()
    }

    @MainActor
    func testPackListHasNoAccessibilityIssues() throws {
        let app = launchedApp()
        let firstTheme = app.cells.firstMatch
        XCTAssertTrue(firstTheme.waitForExistence(timeout: 5), "Expected a seeded theme to open")
        firstTheme.tap()
        try app.performAccessibilityAudit(for: .all.subtracting([.contrast, .elementDetection]))
    }

    @MainActor
    func testAnalyticsShowsSampleData() throws {
        let app = launchedApp()
        let analytics = app.buttons["Analytics"]
        XCTAssertTrue(analytics.waitForExistence(timeout: 5), "Expected the Analytics button")
        analytics.tap()
        let profileSubtitle = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "@packtags"))
        XCTAssertTrue(
            profileSubtitle.firstMatch.waitForExistence(timeout: 5),
            "Expected the sample profile to load")
        XCTAssertTrue(app.switches["Engagement"].exists, "Expected the engagement metric selector")
    }

    @MainActor
    func testSmartHashtagsOpensWithSampleData() throws {
        let app = launchedApp()
        let smartHashtags = app.buttons["Smart Hashtags"]
        XCTAssertTrue(smartHashtags.waitForExistence(timeout: 5), "Expected the Smart Hashtags button")
        smartHashtags.tap()
        XCTAssertTrue(
            app.staticTexts["Hashtag page search"].waitForExistence(timeout: 5),
            "Expected the Smart Hashtags screen to open")
    }

    @MainActor
    func testColdLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            let app = XCUIApplication()
            app.launchArguments += ["-uitests"]
            app.launch()
        }
    }
}
