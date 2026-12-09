//
//  solo_levelingUITests.swift
//  solo-levelingUITests
//
//  Created by Oleg Raskin on 27/05/2026.
//

import XCTest

final class solo_levelingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPrimaryTabsExposeExpectedScreens() throws {
        let app = launchApp()

        XCTAssertTrue(app.staticTexts["Hunter Dashboard"].waitForExistence(timeout: 5))

        app.buttons["Training"].tap()
        XCTAssertTrue(app.staticTexts["Training Protocols"].waitForExistence(timeout: 3))

        app.buttons["Quests"].tap()
        XCTAssertTrue(app.staticTexts["Quest Board"].waitForExistence(timeout: 3))

        app.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["History Archive"].waitForExistence(timeout: 3))

        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Hunter Profile"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testExportProgressPresentsFileExporter() throws {
        let app = launchApp()

        app.buttons["Profile"].tap()
        let exportButton = app.buttons["Export Progress"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 3))
        exportButton.tap()

        let saveButton = app.buttons["Save"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
    }

    @MainActor
    func testRewardTokenHistoryIsReachableFromDashboard() throws {
        let app = launchApp()

        XCTAssertTrue(app.staticTexts["Hunter Dashboard"].waitForExistence(timeout: 5))
        let rewardCard = app.buttons["dashboardRewardTokensCard"]
        XCTAssertTrue(rewardCard.waitForExistence(timeout: 3))
        rewardCard.tap()

        XCTAssertTrue(app.staticTexts["Token Exchange"].waitForExistence(timeout: 3))
        let historySegment = app.segmentedControls["rewardTokenSectionPicker"].buttons["History"]
        XCTAssertTrue(historySegment.waitForExistence(timeout: 3))
        historySegment.tap()

        let emptyState = app.staticTexts["No token history"]
        let historyList = app.otherElements["rewardTokenHistoryList"]
        XCTAssertTrue(emptyState.waitForExistence(timeout: 2) || historyList.waitForExistence(timeout: 2))
    }

    @MainActor
    func testExerciseCardsUseInlineActionsWithoutOverflowMenu() throws {
        let app = launchApp()

        app.buttons["Training"].tap()
        let training = app.buttons["trainingProtocol-1"]
        XCTAssertTrue(training.waitForExistence(timeout: 3))
        training.tap()

        XCTAssertTrue(app.buttons["Exit workout"].waitForExistence(timeout: 3))
        let firstExercise = app.staticTexts["Chest press on machine"]
        XCTAssertTrue(firstExercise.waitForExistence(timeout: 3))
        let firstCard = app.otherElements["exerciseCard-1"]
        XCTAssertTrue(firstCard.exists)
        XCTAssertFalse(app.buttons["exerciseOverflow-1"].exists)

        firstCard.tap()
        XCTAssertTrue(app.buttons["exerciseMetricEdit-1"].waitForExistence(timeout: 3))
        try saveAuditScreenshot(named: "07-training-inline-actions")

        let guideButton = app.buttons["exerciseGuide-1"]
        XCTAssertTrue(guideButton.exists)
        guideButton.tap()
        XCTAssertTrue(app.staticTexts["Exercise Intel"].waitForExistence(timeout: 3))
        guideButton.tap()
        XCTAssertTrue(app.buttons["exerciseMetricEdit-1"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testScreenshotAuditMainScreens() throws {
        let outputPath = ProcessInfo.processInfo.environment["SHADOWFIT_SCREENSHOT_DIR"] ?? "/private/tmp/shadowfit-ui-audit"

        let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

        let app = launchApp()
        XCTAssertTrue(app.staticTexts["Hunter Dashboard"].waitForExistence(timeout: 5))
        try saveScreenshot(named: "01-dashboard", to: outputURL)

        app.buttons["Training"].tap()
        XCTAssertTrue(app.staticTexts["Training Protocols"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "02-training", to: outputURL)

        app.buttons["Quests"].tap()
        XCTAssertTrue(app.staticTexts["Quest Board"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "03-quests", to: outputURL)

        app.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["History Archive"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "04-history", to: outputURL)

        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Hunter Profile"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "05-profile", to: outputURL)

        app.buttons["Dashboard"].tap()
        XCTAssertTrue(app.staticTexts["Hunter Dashboard"].waitForExistence(timeout: 3))
        let rewardCard = app.buttons["dashboardRewardTokensCard"]
        XCTAssertTrue(rewardCard.waitForExistence(timeout: 3))
        rewardCard.tap()
        XCTAssertTrue(app.staticTexts["Token Exchange"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "06-rewards", to: outputURL)
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        return app
    }

    @MainActor
    private func saveScreenshot(named name: String, to directory: URL) throws {
        let url = directory.appendingPathComponent("\(name).png")
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
    }

    @MainActor
    private func saveAuditScreenshot(named name: String) throws {
        let outputPath = ProcessInfo.processInfo.environment["SHADOWFIT_SCREENSHOT_DIR"] ?? "/private/tmp/shadowfit-ui-audit"
        let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        try saveScreenshot(named: name, to: outputURL)
    }
}
