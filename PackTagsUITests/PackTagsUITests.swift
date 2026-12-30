import XCTest

final class PackTagsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchedApp(textSize: String = "UICTContentSizeCategoryL", arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uitests", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize] + arguments
        app.launch()
        return app
    }

    @MainActor
    private func expectNoAccessibilityIssues(
        in app: XCUIApplication,
        for audits: XCUIAccessibilityAuditType = .all,
        file: StaticString = #filePath,
        line: UInt = #line,
        ignoring isAcceptable: @escaping (XCUIAccessibilityAuditIssue) -> Bool = { _ in false }
    ) throws {
        var problems: [String] = []
        try app.performAccessibilityAudit(for: audits) { issue in
            guard !isAcceptable(issue), !Self.isAReadableContrast(issue) else { return true }
            problems.append(Self.description(of: issue))
            return true
        }
        XCTAssertTrue(problems.isEmpty, problems.joined(separator: "\n"), file: file, line: line)
    }

    @MainActor
    private static func isAReadableContrast(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        guard issue.auditType == .contrast, let element = issue.element, element.isHittable else { return false }
        return MeasuredContrast(of: element.screenshot().image)?.isReadable == true
    }

    @MainActor
    private static func description(of issue: XCUIAccessibilityAuditIssue) -> String {
        guard let element = issue.element, element.exists else {
            return "\(issue.compactDescription) on an element the audit cannot name"
        }
        return "\(issue.compactDescription) on \"\(element.label)\" at \(element.frame)"
    }

    @MainActor
    func testThemeListHasNoAccessibilityIssues() throws {
        let app = launchedApp()
        try expectNoAccessibilityIssues(in: app, for: .all.subtracting(Self.textSizeAudits)) { issue in
            Self.isAThemeCardCountMisreadEvenInSolidBlack(issue)
        }
        try expectNoAccessibilityIssues(in: app, for: Self.textSizeAudits) { issue in
            Self.isOnAnElementTheAuditCannotName(issue)
        }
    }

    @MainActor
    func testVoiceOverReadsAThemeAsOneButtonWithItsNameAndCount() throws {
        let app = launchedApp()
        let theme = app.buttons["Food, 180 hashtags"]
        XCTAssertTrue(theme.waitForExistence(timeout: 5), "Expected one button for the whole theme")

        theme.tap()
        XCTAssertTrue(firstPack(in: app).waitForExistence(timeout: 5), "Expected the theme to open on its packs")
    }

    @MainActor
    func testAThemeMovesWithItsMenu() throws {
        let app = launchedApp()
        let third = app.cells.element(boundBy: 2).buttons.firstMatch
        let fourth = app.cells.element(boundBy: 3).buttons.firstMatch
        XCTAssertTrue(fourth.waitForExistence(timeout: 5), "Expected four seeded themes")
        let (thirdName, fourthName) = (third.label, fourth.label)

        third.press(forDuration: 1)
        let moveLater = app.buttons["Move later"]
        XCTAssertTrue(moveLater.waitForExistence(timeout: 5), "Expected the menu to offer Move later")
        XCTAssertTrue(app.buttons["Move earlier"].exists, "Expected the menu to offer Move earlier")
        moveLater.tap()

        let hasMoved = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in third.label == fourthName && fourth.label == thirdName }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [hasMoved], timeout: 5), .completed, "Expected the two themes to change places")
    }

    @MainActor
    func testThemeCardTextGrowsWithTheTextSize() throws {
        let defaultHeight = themeCardTitleHeight(in: launchedApp())
        let largestHeight = themeCardTitleHeight(in: launchedApp(textSize: "UICTContentSizeCategoryAccessibilityXXXL"))
        XCTAssertGreaterThan(largestHeight, defaultHeight * 2)
    }

    @MainActor
    private func themeCardTitleHeight(in app: XCUIApplication) -> CGFloat {
        let title = app.staticTexts["Food"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5), "Expected the seeded Food theme card")
        return title.frame.height
    }

    @MainActor
    func testPackListHasNoAccessibilityIssues() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        let themeTitle = "Food"
        try expectNoAccessibilityIssues(in: app) { issue in
            Self.isTheTitleOverTheCoverPhoto(issue, title: themeTitle) || Self.isTextTheAuditCannotLocate(issue)
        }
        for cell in app.cells.allElementsBoundByIndex where cell.isHittable {
            let copyButton = cell.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Copy hashtag")).firstMatch
            XCTAssertTrue(copyButton.exists, "Expected each visible pack to name its Copy button")
            let pack = cell.buttons.matching(NSPredicate(format: "label MATCHES %@", "hashtag \\S+, \\d+ hashtags?")).firstMatch
            XCTAssertTrue(pack.exists, "Expected each visible pack to speak its first hashtag in full and its total")
        }
    }

    @MainActor
    func testCopySitsUnderThePackWithVeryLargeText() throws {
        let app = launchedApp(textSize: "UICTContentSizeCategoryAccessibilityXXXL")
        openFirstPackList(in: app)
        let pack = firstPack(in: app)
        let copyButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Copy hashtag")).firstMatch
        XCTAssertTrue(copyButton.isHittable, "Expected the Copy button to stay within reach")
        XCTAssertGreaterThanOrEqual(copyButton.frame.minY, pack.frame.maxY, "Expected Copy to leave the pack the full width")
        try expectNoAccessibilityIssues(in: app, for: .textClipped)
    }

    @MainActor
    func testTappingAPackOpensItInTheEditor() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        firstPack(in: app).tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5), "Expected the editor to open on the pack")
    }

    @MainActor
    func testEditorHasNoAccessibilityIssues() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        firstPack(in: app).tap()
        let hashtags = app.textViews["Hashtags"]
        XCTAssertTrue(hashtags.waitForExistence(timeout: 5), "Expected the editor to name its text")
        let packListIsCovered = expectation(for: NSPredicate(format: "hittable == false"), evaluatedWith: firstPack(in: app))
        wait(for: [packListIsCovered], timeout: 5)
        let save = app.buttons["Save"].firstMatch
        XCTAssertEqual(MeasuredContrast(of: save.screenshot().image)?.isReadable, true, "Expected Save to be readable")
        try expectNoAccessibilityIssues(in: app) { issue in
            Self.isOnAnElementTheAuditCannotName(issue)
        }
    }

    @MainActor
    func testSelectionModeLetsVoiceOverPickEachHashtag() throws {
        for textSize in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launchedApp(textSize: textSize)
            openFirstPackList(in: app)
            firstPack(in: app).tap()
            XCTAssertTrue(app.textViews["Hashtags"].waitForExistence(timeout: 5), "Expected the editor to open on the pack")
            XCTAssertTrue(app.descendants(matching: .any)["All your hashtags"].firstMatch.exists, "Expected a heading above the text")
            let text = app.textViews.firstMatch
            let endBeforeSelecting = text.frame.maxY
            app.buttons["Select hashtags"].tap()

            let hashtag = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'hashtag ' AND NOT label CONTAINS ','")).firstMatch
            XCTAssertTrue(hashtag.waitForExistence(timeout: 5), "Expected each hashtag to be a button")
            XCTAssertTrue(hashtag.isHittable, "Expected the pack to open on its first hashtag")
            XCTAssertFalse(hashtag.isSelected, "Expected no hashtag to start selected")
            hashtag.tap()
            let isSelected = expectation(for: NSPredicate(format: "selected == true"), evaluatedWith: hashtag)
            wait(for: [isSelected], timeout: 5)
            XCTAssertTrue(app.buttons["Done"].exists, "Expected the action bar to offer Done")
            let title = app.descendants(matching: .any)["Food, 180 hashtags"].firstMatch
            XCTAssertTrue(title.exists, "Expected VoiceOver to reach the top section with any text size")
            if textSize == "UICTContentSizeCategoryL" {
                XCTAssertEqual(text.frame.maxY, endBeforeSelecting, accuracy: 1, "Expected the text to stay still when the bar appears")
            }
            XCTAssertLessThan(text.frame.maxY, app.buttons["Done"].frame.minY, "Expected the text to end above the action bar")
            try expectNoAccessibilityIssues(in: app, for: .all.subtracting(Self.textSizeAudits).subtracting([.contrast, .elementDetection]))
        }
    }

    @MainActor
    func testSwipingAPackOffersDelete() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        firstPack(in: app).swipeLeft()
        XCTAssertTrue(app.buttons["Delete pack"].waitForExistence(timeout: 5), "Expected the swipe to offer to delete the pack")
    }

    @MainActor
    func testAThemePageClosesWithItsBackButtonAndWithASwipeFromTheEdge() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Smart Hashtags"].waitForExistence(timeout: 5), "Expected Back to return to the themes")

        openFirstPackList(in: app)
        app.swipeUp()
        app.swipeUp()
        let leftEdge = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.7))
        let rightSide = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
        leftEdge.press(forDuration: 0.05, thenDragTo: rightSide)
        XCTAssertTrue(app.buttons["Smart Hashtags"].waitForExistence(timeout: 5), "Expected the swipe to return to the themes")
    }

    @MainActor
    func testRedirectMessageClosesWithItsOkButton() throws {
        let app = launchedApp(arguments: ["-Instagram Username", "packtags.app"])
        openFirstPackList(in: app)
        app.buttons["Instagram redirect"].tap()
        let ok = app.alerts.buttons["Ok"]
        XCTAssertTrue(ok.waitForExistence(timeout: 5), "Expected the message to offer a way to close it")
        ok.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5), "Expected the message to close")
    }

    @MainActor
    private func openFirstPackList(in app: XCUIApplication) {
        let firstTheme = app.cells.firstMatch
        XCTAssertTrue(firstTheme.waitForExistence(timeout: 5), "Expected a seeded theme to open")
        firstTheme.tap()
        XCTAssertTrue(app.buttons["Smart Hashtags"].waitForNonExistence(timeout: 10), "Expected the theme list to leave the screen")
        XCTAssertTrue(firstPack(in: app).waitForExistence(timeout: 5), "Expected the theme to show its packs")
    }

    @MainActor
    private func firstPack(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "hashtag ")).firstMatch
    }

    @MainActor
    func testRedirectMessageEditsTheAccountFromTheCurrentOne() throws {
        let app = launchedApp(arguments: ["-Instagram Username", "packtags.app"])
        openFirstPackList(in: app)
        let redirect = app.buttons["Instagram redirect"]
        XCTAssertTrue(redirect.waitForExistence(timeout: 5), "Expected the Instagram redirect button")
        redirect.tap()
        let edit = app.alerts.buttons["Edit"]
        if !edit.waitForExistence(timeout: 3) {
            app.alerts.buttons["Ok"].tap()
            redirect.tap()
        }
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "Expected the redirect message to offer Edit")
        edit.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Expected the account field")
        XCTAssertEqual(field.value as? String, "packtags.app")
        XCTAssertTrue(app.alerts.buttons["Done"].isEnabled, "Expected the current account to be saved as is")
    }

    @MainActor
    private static func isAThemeCardCountMisreadEvenInSolidBlack(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .contrast && issue.element?.label.hasSuffix(" hashtags") == true
    }

    private static let textSizeAudits: XCUIAccessibilityAuditType = [.dynamicType, .textClipped]

    private static func isOnAnElementTheAuditCannotName(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.element == nil
    }

    private static func isTextTheAuditCannotLocate(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        [.elementDetection, .textClipped].contains(issue.auditType) && issue.element == nil
    }

    @MainActor
    private static func isTheTitleOverTheCoverPhoto(_ issue: XCUIAccessibilityAuditIssue, title: String) -> Bool {
        issue.auditType == .contrast && issue.element?.label == title
    }

    @MainActor
    func testSettingsHasNoAccessibilityIssues() throws {
        for textSize in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launchedApp(textSize: textSize)
            openSettings(in: app)
            try expectNoAccessibilityIssues(in: app)
        }
    }

    @MainActor
    func testVoiceOverReadsASettingsRowAsAButtonUnlessItHasASwitch() throws {
        let app = launchedApp()
        openSettings(in: app)

        XCTAssertEqual(app.buttons.matching(identifier: "Facebook Login").count, 1, "Expected one button for the whole row")
        XCTAssertEqual(app.switches.count, 2, "Expected a switch only on Save & Shuffle and Keep Packs Order")
    }

    @MainActor
    func testReplayingTheIntroductionComesBackToTheSettingsWhichThenClose() throws {
        let app = launchedApp()
        openSettings(in: app)
        openSettingsRow("On Board", in: app)
        app.buttons["Next"].tap()
        app.buttons["Next"].tap()
        app.buttons["Get Started"].tap()

        let close = app.buttons["Close settings"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "Expected to come back to the settings")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5), "Expected the settings to close")
        XCTAssertTrue(app.buttons["Settings"].isHittable, "Expected to come back to the theme list")
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) {
        let settings = app.buttons["Settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5), "Expected the Settings button")
        settings.tap()
        let quantity = app.descendants(matching: .any)["Quantity Per Pack"].firstMatch
        XCTAssertTrue(quantity.waitForExistence(timeout: 5), "Expected the settings to open")
    }

    @MainActor
    func testIntroductionCanBeReadAndLeftAtEveryTextSize() throws {
        for textSize in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launchedApp(textSize: textSize, arguments: ["-isNewUser", "NO"])
            try auditIntroductionPage(titled: "Welcome", in: app)
            app.pageIndicators.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            try auditIntroductionPage(titled: "Unique", in: app)
            app.buttons["Next"].doubleTap()
            try auditIntroductionPage(titled: "Analytics", in: app)
            app.buttons["Get Started"].tap()
            XCTAssertTrue(app.buttons["Get Started"].waitForNonExistence(timeout: 5), "Expected the introduction to close")
        }
    }

    @MainActor
    private func auditIntroductionPage(titled title: String, in app: XCUIApplication) throws {
        let page = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        let pageIsShown = expectation(for: NSPredicate(format: "hittable == true"), evaluatedWith: page)
        wait(for: [pageIsShown], timeout: 5)
        try expectNoAccessibilityIssues(in: app)
    }

    @MainActor
    func testAnalyticsShowsSampleData() throws {
        let app = launchedApp()
        let analytics = app.buttons["Analytics"]
        XCTAssertTrue(analytics.waitForExistence(timeout: 5), "Expected the Analytics button")
        analytics.tap()
        let profileSubtitle = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "packtags,"))
        XCTAssertTrue(
            profileSubtitle.firstMatch.waitForExistence(timeout: 5),
            "Expected the sample profile to load")
        XCTAssertTrue(app.buttons["Engagement"].exists, "Expected the engagement metric selector")
    }

    @MainActor
    private func openSmartHashtags(in app: XCUIApplication) {
        let smartHashtags = app.buttons["Smart Hashtags"]
        XCTAssertTrue(smartHashtags.waitForExistence(timeout: 5), "Expected the Smart Hashtags button")
        smartHashtags.tap()
    }

    @MainActor
    func testSmartHashtagsOpensWithSampleData() throws {
        let app = launchedApp()
        openSmartHashtags(in: app)
        XCTAssertTrue(
            app.staticTexts["Hashtag page search"].waitForExistence(timeout: 5),
            "Expected the Smart Hashtags screen to open")
    }

    @MainActor
    func testSmartHashtagsCopiesTheEditedSelection() throws {
        let app = launchedApp()
        openSmartHashtags(in: app)
        let hashtagField = app.textFields["Enter a hashtag"]
        XCTAssertTrue(hashtagField.waitForExistence(timeout: 5), "Expected the hashtag search field")
        hashtagField.tap()
        hashtagField.typeText("travel\n")
        let poolTags = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'hashtag ' AND label CONTAINS ','"))
        let selectedTags = poolTags.matching(NSPredicate(format: "selected == true"))
        XCTAssertTrue(poolTags.firstMatch.waitForExistence(timeout: 5), "Expected the pool of sample hashtags")
        XCTAssertGreaterThan(selectedTags.count, 0, "Expected the most used hashtags to be preselected")

        for _ in 0..<poolTags.count where selectedTags.count > 0 {
            selectedTags.firstMatch.tap()
        }
        let chooseHashtags = app.buttons["Choose hashtags"]
        XCTAssertTrue(chooseHashtags.waitForExistence(timeout: 2), "Expected the copy button to ask for a choice")
        XCTAssertFalse(chooseHashtags.isEnabled, "Expected nothing to copy without a selection")

        poolTags.firstMatch.tap()
        let copyOneHashtag = app.buttons["Copy 1 hashtag"]
        XCTAssertTrue(copyOneHashtag.waitForExistence(timeout: 2), "Expected the copy button to count the selection")
        copyOneHashtag.tap()

        XCTAssertTrue(app.buttons["Copied"].waitForExistence(timeout: 2), "Expected the copy to be confirmed")
        XCTAssertEqual(app.state, .runningForeground, "Expected the app to survive the copy")
    }

    @MainActor
    func testConnectionScreensHaveNoAccessibilityIssues() throws {
        for textSize in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launchedApp(textSize: textSize, arguments: ["-setupInfoShown", "YES"])
            openSettings(in: app)
            openSettingsRow("Instagram Setup", in: app)
            XCTAssertTrue(app.buttons["Open Instagram"].waitForExistence(timeout: 5), "Expected the Instagram help to open")
            try expectNoAccessibilityIssues(in: app, for: Self.auditsReadingThroughTheBlur)
            app.buttons["Close"].tap()
            XCTAssertTrue(app.buttons["Open Instagram"].waitForNonExistence(timeout: 5), "Expected the Instagram help to close")

            openSettingsRow("Facebook Login", in: app)
            XCTAssertTrue(app.buttons["Reset Facebook Login"].waitForExistence(timeout: 5), "Expected the login to open")
            refuseTrackingIfAsked()
            try expectNoAccessibilityIssues(in: app, for: Self.auditsReadingThroughTheBlur) { issue in
                issue.auditType == .dynamicType && issue.element?.label == "Setup"
            }
        }
    }

    private static let auditsReadingThroughTheBlur: XCUIAccessibilityAuditType = .all.subtracting(.contrast)

    @MainActor
    private func openSettingsRow(_ title: String, in app: XCUIApplication) {
        let row = app.buttons[title].firstMatch
        for _ in 0..<6 where !row.isHittable {
            app.swipeUp(velocity: .slow)
        }
        row.tap()
    }

    @MainActor
    private func refuseTrackingIfAsked() {
        let request = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        guard request.waitForExistence(timeout: 3) else { return }
        let refuseButton = request.buttons.element(boundBy: 0)
        refuseButton.tap()
        XCTAssertTrue(request.waitForNonExistence(timeout: 5), "Expected the tracking request to close")
    }

    @MainActor
    func testAnalyticsHasNoAccessibilityIssues() throws {
        let app = launchedApp()
        openAnalytics(in: app)
        try expectNoAccessibilityIssues(in: app, for: .all.subtracting(Self.textSizeAudits).subtracting(.contrast)) { issue in
            Self.isOnAnElementTheAuditCannotName(issue)
        }

        let appWithVeryLargeText = launchedApp(textSize: "UICTContentSizeCategoryAccessibilityXXXL")
        openAnalytics(in: appWithVeryLargeText)
        try expectNoAccessibilityIssues(in: appWithVeryLargeText, for: .all.subtracting(.contrast)) { issue in
            Self.isTheFormulaDrawnWithSymbols(issue)
        }
    }

    @MainActor
    private static func isTheFormulaDrawnWithSymbols(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .textClipped && issue.element?.label.contains(" + ") == true
    }

    @MainActor
    private func openAnalytics(in app: XCUIApplication) {
        app.buttons["Analytics"].tap()
        XCTAssertTrue(app.buttons["Engagement"].waitForExistence(timeout: 5), "Expected the analytics to open")
    }

    @MainActor
    func testVoiceOverChoosesASmartHashtagAndHearsTheNewSummary() throws {
        let app = launchedApp()
        searchForTravel(in: app)
        let travel = app.buttons["hashtag travel, 10 posts"]
        let summary = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Hashtags of the 10 top posts'")).firstMatch
        XCTAssertTrue(travel.isSelected, "Expected the most used hashtag to start chosen")
        XCTAssertTrue(summary.label.contains(". hashtag travel"), "Expected the title to read the chosen hashtags")

        travel.tap()

        let isLeftOut = expectation(for: NSPredicate(format: "selected == false"), evaluatedWith: travel)
        wait(for: [isLeftOut], timeout: 5)
        XCTAssertFalse(summary.label.contains(". hashtag travel"), "Expected the title to stop reading it")
    }

    @MainActor
    func testVoiceOverSavesTheChosenHashtagsInATheme() throws {
        let app = launchedApp()
        searchForTravel(in: app)
        app.buttons["Add to a theme"].tap()
        let newTheme = app.buttons["New theme hashtag travel"]
        XCTAssertTrue(newTheme.waitForExistence(timeout: 5), "Expected the menu to offer a new theme")
        newTheme.tap()
        app.buttons["Close"].firstMatch.tap()

        let savedTheme = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'hashtag travel, '")).firstMatch
        for _ in 0..<6 where !savedTheme.exists { app.swipeUp() }
        XCTAssertTrue(savedTheme.exists, "Expected the new theme in the notebook")
    }

    @MainActor
    func testSmartHashtagsHasNoAccessibilityIssues() throws {
        for textSize in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryAccessibilityXXXL"] {
            let app = launchedApp(textSize: textSize)
            searchForTravel(in: app)
            try expectNoAccessibilityIssues(in: app) { issue in
                Self.isOnTheSearchFieldKeptReadable(issue)
                    || Self.isAContrastTheAuditCannotLocate(issue)
                    || Self.isTheContrastOfTheReadableSaveCaption(issue)
                    || Self.isTheContrastOfTextBelowTheScreen(issue, in: app)
            }
        }
    }

    @MainActor
    private func searchForTravel(in app: XCUIApplication) {
        openSmartHashtags(in: app)
        let hashtagField = app.textFields["Enter a hashtag"]
        XCTAssertTrue(hashtagField.waitForExistence(timeout: 5), "Expected the hashtag search field")
        hashtagField.tap()
        hashtagField.typeText("travel\n")
        XCTAssertTrue(app.buttons["hashtag travel, 10 posts"].waitForExistence(timeout: 5), "Expected the sample hashtags")
    }

    @MainActor
    func testHashtagsAreReadableInDarkMode() throws {
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        let app = launchedApp()
        searchForTravel(in: app)
        try expectNoAccessibilityIssues(in: app, for: .contrast) { issue in
            issue.element?.label.hasPrefix("hashtag ") != true
        }
    }

    @MainActor
    private static func isOnTheSearchFieldKeptReadable(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        textSizeAudits.contains(issue.auditType) && issue.element?.elementType == .textField
    }

    @MainActor
    private static func isTheContrastOfTextBelowTheScreen(_ issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) -> Bool {
        guard issue.auditType == .contrast, let text = issue.element else { return false }
        return text.frame.midY > app.frame.maxY
    }

    @MainActor
    private static func isAContrastTheAuditCannotLocate(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .contrast && issue.element == nil
    }

    @MainActor
    private static func isTheContrastOfTheReadableSaveCaption(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        issue.auditType == .contrast
            && issue.element?.elementType == .staticText
            && issue.element?.label == "Add to a theme"
    }

    @MainActor
    func testTurningTheIPhoneKeepsTheIntroductionPage() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchedApp(arguments: ["-isNewUser", "NO"])
        app.buttons["Next"].tap()
        app.buttons["Next"].tap()
        let lastPageButton = app.buttons["Get Started"]
        XCTAssertTrue(lastPageButton.waitForExistence(timeout: 5), "Expected the last page")

        turn(app, to: .landscapeLeft)
        XCTAssertTrue(lastPageButton.isHittable, "Expected to stay on the last page")

        turn(app, to: .portrait)
        XCTAssertTrue(lastPageButton.isHittable, "Expected to stay on the last page")
    }

    @MainActor
    func testTurningTheIPhoneKeepsTheTypedTextAndTheChosenHashtag() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchedApp()
        openFirstPackList(in: app)
        firstPack(in: app).tap()
        let editor = app.textViews.firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "Expected the editor to open")
        editor.tap()
        editor.typeText(" #turned #")

        turn(app, to: .landscapeRight)
        XCTAssertTrue(app.buttons["Save"].isHittable, "Expected to save with the keyboard open")
        XCTAssertTrue(app.buttons["Cancel"].isHittable, "Expected to close with the keyboard open")

        app.buttons["Select hashtags"].tap()
        let hashtag = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'hashtag ' AND NOT label CONTAINS ','")).firstMatch
        XCTAssertTrue(hashtag.waitForExistence(timeout: 5), "Expected each hashtag to be a button")
        hashtag.tap()
        turn(app, to: .portrait)
        XCTAssertTrue(hashtag.isSelected, "Expected to keep the chosen hashtag")
        let title = app.descendants(matching: .any)["Food, 181 hashtags"].firstMatch
        XCTAssertTrue(title.exists, "Expected to keep the typed hashtag")
    }

    @MainActor
    func testAButtonHidesTheKeyboardAndKeepsTheEditorOpen() throws {
        let app = launchedApp()
        openFirstPackList(in: app)
        firstPack(in: app).tap()
        let editor = app.textViews["Hashtags"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "Expected the editor to open")
        let hideKeyboard = app.buttons["Hide keyboard"]
        XCTAssertFalse(hideKeyboard.exists, "Expected no button without a keyboard")
        XCTAssertEqual(editor.value as? String, "180 hashtags", "Expected to say only the count before typing")

        editor.tap()
        XCTAssertTrue(hideKeyboard.waitForExistence(timeout: 5), "Expected a button to hide the keyboard")
        app.buttons["Search"].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5), "Expected to search from the keyboard")
        app.buttons["Done"].tap()
        if !hideKeyboard.waitForExistence(timeout: 3) { editor.tap() }
        hideKeyboard.tap()

        XCTAssertTrue(hideKeyboard.waitForNonExistence(timeout: 5), "Expected the button to leave with the keyboard")
        XCTAssertTrue(editor.isHittable, "Expected the editor to stay open")
    }

    @MainActor
    func testTheEditorKeepsTheThemeNameAndItsToolsWithVeryLargeTextOnItsSide() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchedApp(textSize: "UICTContentSizeCategoryAccessibilityL")
        openFirstPackList(in: app)
        firstPack(in: app).tap()
        XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 5), "Expected the editor to open")

        turn(app, to: .landscapeLeft)
        let title = app.descendants(matching: .any)["Food, 180 hashtags"].firstMatch
        XCTAssertTrue(title.exists, "Expected to know which theme is open and its hashtag count")
        for tool in ["Select hashtags", "Shuffle hashtags", "Text Recognition", "Edit picture", "Rename"] {
            XCTAssertTrue(app.buttons[tool].isHittable, "Expected to reach \(tool) without scrolling")
        }
    }

    @MainActor
    func testSmartHashtagsCanAllBeReachedWithTheIPhoneOnItsSide() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launchedApp()
        searchForTravel(in: app)
        turn(app, to: .landscapeLeft)

        XCTAssertTrue(app.buttons["hashtag travel, 10 posts"].isHittable, "Expected the hashtags to show")
        let copy = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Copy '")).firstMatch
        for _ in 0..<3 where !copy.isHittable { app.swipeUp() }
        XCTAssertTrue(copy.isHittable, "Expected to scroll to the copy button")
    }

    @MainActor
    private func turn(_ app: XCUIApplication, to orientation: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = orientation
        let hasTurned = NSPredicate { _, _ in
            MainActor.assumeIsolated { (app.frame.width > app.frame.height) == orientation.isLandscape }
        }
        wait(for: [expectation(for: hasTurned, evaluatedWith: nil)], timeout: 5)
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
