//
//  solo_levelingUITests.swift
//  solo-levelingUITests
//
//  Created by Oleg Raskin on 27/05/2026.
//

import XCTest

final class SoloLevelingUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPrimaryTabsExposeExpectedScreens() {
        let app = launchApp()

        XCTAssertTrue(app.staticTexts["Today"].waitForExistence(timeout: 5))

        app.buttons["Training"].tap()
        XCTAssertTrue(app.staticTexts["Training Protocols"].waitForExistence(timeout: 3))

        app.buttons["Quests"].tap()
        XCTAssertTrue(app.staticTexts["Quest Board"].waitForExistence(timeout: 3))

        app.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["History Archive"].waitForExistence(timeout: 3))

        app.buttons["Profile"].tap()
        XCTAssertTrue(app.staticTexts["Hunter Profile"].waitForExistence(timeout: 3))
        let records = app.segmentedControls["profileSectionPicker"].buttons["Records"]
        XCTAssertTrue(records.waitForExistence(timeout: 3))
        scrollIntoView(records, in: app)
        records.tap()
        let mastery = app.buttons["profileExerciseMastery"]
        XCTAssertTrue(mastery.waitForExistence(timeout: 3))
        scrollIntoView(mastery, in: app)
        mastery.tap()
        XCTAssertTrue(app.navigationBars["Exercise Mastery"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testExportProgressPresentsFileExporter() {
        launchFiles()
        let app = launchApp()

        app.buttons["Profile"].tap()
        let settings = app.buttons["profileSettingsButton"]
        XCTAssertTrue(settings.waitForExistence(timeout: 3))
        settings.tap()
        let exportButton = app.buttons["Export Progress"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 3))
        scrollIntoView(exportButton, in: app)
        exportButton.tap()

        let saveButton = app.buttons["Save"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 20), "The system file exporter should show its Save action")
        let cancel = app.buttons["Cancel"]
        if cancel.isHittable {
            cancel.tap()
        }
    }

    @MainActor
    func testProfileRankEmblemScrollsWithHunterCard() {
        let app = launchApp()

        app.buttons["Profile"].tap()
        let badge = app.descendants(matching: .any)["profileRankEmblem"]
        XCTAssertTrue(badge.waitForExistence(timeout: 3))
        let originalFrame = badge.frame
        XCTAssertFalse(originalFrame.isEmpty)

        let profile = app.scrollViews.firstMatch
        profile.swipeUp()
        XCTAssertTrue(!badge.exists || badge.frame.maxY < originalFrame.midY)
        profile.swipeDown()
        XCTAssertTrue(badge.waitForExistence(timeout: 3))
        XCTAssertEqual(badge.frame.midY, originalFrame.midY, accuracy: 2)
        XCTAssertEqual(badge.frame.height, originalFrame.height, accuracy: 2)
    }

    @MainActor
    func testHistoryCalendarSelectsADayAndReturnsToToday() throws {
        let app = launchApp()
        let calendar = Calendar.current
        let today = Date.now
        let dayNumber = calendar.component(.day, from: today)
        let otherDay = dayNumber == 1 ? 2 : 1

        app.buttons["History"].tap()
        let dayButton = app.buttons["historyCalendarDay-\(otherDay)"]
        XCTAssertTrue(dayButton.waitForExistence(timeout: 3))
        scrollIntoView(dayButton, in: app)
        dayButton.tap()
        XCTAssertTrue(dayButton.isSelected)

        let previous = app.buttons["Previous month"]
        let month = try XCTUnwrap(calendar.dateInterval(of: .month, for: today)?.start)
        let previousMonth = try XCTUnwrap(calendar.date(byAdding: .month, value: -1, to: month))
        previous.tap()
        let monthTitle = previousMonth.formatted(.dateTime.month(.wide).year())
        XCTAssertTrue(app.staticTexts[monthTitle].waitForExistence(timeout: 3))
        XCTAssertFalse(dayButton.isSelected)

        app.buttons["Jump to today"].tap()
        let todayButton = app.buttons["historyCalendarDay-\(dayNumber)"]
        XCTAssertTrue(todayButton.waitForExistence(timeout: 3))
        XCTAssertTrue(todayButton.isSelected)
        try saveAuditScreenshot(named: "15-history-calendar")

        let presentation = app.segmentedControls["historyPresentationPicker"]
        if !presentation.isHittable {
            app.swipeDown()
        }
        presentation.buttons["Timeline"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["historyFilterPicker"].waitForExistence(timeout: 3))
        XCTAssertTrue(todayButton.waitForNonExistence(timeout: 3))
        presentation.buttons["Calendar"].tap()
        XCTAssertTrue(todayButton.waitForExistence(timeout: 3))
        XCTAssertTrue(todayButton.isSelected)
    }

    @MainActor
    func testRewardTokenHistoryIsReachableFromDashboard() {
        let app = launchApp()

        XCTAssertTrue(app.staticTexts["Today"].waitForExistence(timeout: 5))
        let rewardCard = app.buttons["dashboardRewardTokensCard"]
        XCTAssertTrue(rewardCard.waitForExistence(timeout: 3))
        scrollIntoView(rewardCard, in: app)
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
        let training = app.buttons["enterCurrentGateButton"]
        XCTAssertTrue(training.waitForExistence(timeout: 3))
        scrollIntoView(training, in: app)
        training.tap()

        XCTAssertTrue(app.buttons["Exit workout"].waitForExistence(timeout: 3))
        let firstCard = app.otherElements["exerciseCard-1"]
        XCTAssertTrue(firstCard.waitForExistence(timeout: 3))
        XCTAssertTrue(firstCard.staticTexts["Chest press on machine"].exists)
        XCTAssertFalse(app.buttons["exerciseOverflow-1"].exists)

        XCTAssertTrue(firstCard.buttons["Reps"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["exerciseMetricEdit-1"].exists)
        try saveAuditScreenshot(named: "07-training-inline-actions")

        let guideButton = app.buttons["exerciseGuide-1"]
        XCTAssertTrue(guideButton.exists)
        guideButton.tap()
        XCTAssertTrue(app.staticTexts["Exercise Intel"].waitForExistence(timeout: 3))
        try saveAuditScreenshot(named: "07b-exercise-intel")
        guideButton.tap()
        XCTAssertTrue(firstCard.buttons["Reps"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testTodayResumesAtTheNextSetAfterKeepingDraft() {
        let app = launchApp(sessionID: UUID())
        let today = app.buttons["todayPrimaryAction"]
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        XCTAssertTrue(today.isHittable)
        XCTAssertEqual(today.label, "Start workout")
        today.tap()

        let activeSet = app.staticTexts["workoutCurrentSet"]
        XCTAssertTrue(activeSet.waitForExistence(timeout: 3))
        XCTAssertEqual(activeSet.label, "Set 1 of 3")
        let logSet = app.buttons["completeSetButton"]
        XCTAssertTrue(logSet.isHittable)
        let reps = app.buttons["Reps"]
        XCTAssertEqual(reps.value as? String, "10")
        let decreaseReps = app.buttons["Decrease reps"]
        XCTAssertTrue(decreaseReps.isHittable)
        decreaseReps.tap()
        XCTAssertEqual(reps.value as? String, "9")
        logSet.tap()

        let skipRest = app.buttons["skipRestButton"]
        XCTAssertTrue(skipRest.waitForExistence(timeout: 3))
        skipRest.tap()
        XCTAssertEqual(activeSet.label, "Set 2 of 3")

        app.buttons["Exit workout"].tap()
        let keepDraft = app.buttons["Keep Draft"]
        XCTAssertTrue(keepDraft.waitForExistence(timeout: 3))
        keepDraft.tap()
        XCTAssertTrue(today.waitForExistence(timeout: 3))
        app.terminate()
        app.launch()

        XCTAssertTrue(today.waitForExistence(timeout: 5))
        XCTAssertEqual(today.label, "Resume workout")
        today.tap()
        XCTAssertTrue(activeSet.waitForExistence(timeout: 3))
        XCTAssertEqual(activeSet.label, "Set 2 of 3")
        XCTAssertEqual(reps.value as? String, "9")
        XCTAssertTrue(logSet.isHittable)
    }

    @MainActor
    func testExactRepsEntryValidatesAndUndoRestoresTheActiveSet() {
        let app = launchApp()
        let start = app.buttons["todayPrimaryAction"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        let reps = app.buttons["Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: 3))
        reps.tap()

        let input = app.textFields["workoutExactMetricInput"]
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        XCTAssertEqual(input.label, "Reps")
        XCTAssertEqual(app.textFields.count, 1)
        replaceText(in: input, with: "0")
        let save = app.buttons["saveMetricsButton"]
        XCTAssertFalse(save.isEnabled)
        replaceText(in: input, with: "12")
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(reps.waitForExistence(timeout: 3))
        XCTAssertEqual(reps.value as? String, "12")
        let weight = app.buttons["Weight"]
        weight.tap()
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        XCTAssertEqual(input.label, "Weight (kg)")
        replaceText(in: input, with: "37.5")
        save.tap()
        XCTAssertTrue(weight.waitForExistence(timeout: 3))
        XCTAssertEqual(weight.value as? String, "37.5 kg")
        XCTAssertEqual(reps.value as? String, "12")
        app.buttons["completeSetButton"].tap()
        let skip = app.buttons["skipRestButton"]
        XCTAssertTrue(skip.waitForExistence(timeout: 3))
        app.buttons["Add 15 seconds"].tap()
        app.buttons["Subtract 15 seconds"].tap()
        skip.tap()
        XCTAssertEqual(app.staticTexts["workoutCurrentSet"].label, "Set 2 of 3")
        let undo = app.buttons["exerciseUndo-1"]
        scrollIntoView(undo, in: app)
        undo.tap()
        XCTAssertEqual(app.staticTexts["workoutCurrentSet"].label, "Set 1 of 3")

        app.buttons["Exit workout"].tap()
        app.alerts["Exit workout?"].buttons["Discard"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 3))
        XCTAssertEqual(start.label, "Start workout")
    }

    @MainActor
    func testLoggingRecoveryUpdatesTodayRecommendation() {
        let app = launchApp()
        app.buttons["Quests"].tap()
        let weekly = app.segmentedControls.buttons["Weekly"]
        XCTAssertTrue(weekly.waitForExistence(timeout: 3))
        weekly.tap()
        XCTAssertTrue(app.buttons["questDetails-Keep 1-2 rest days"].waitForExistence(timeout: 3))
        app.buttons["Today"].tap()

        let action = app.buttons["todayPrimaryAction"]
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        XCTAssertEqual(action.label, "Start workout")

        let restShortcut = app.buttons["dashboardRestDay"]
        XCTAssertTrue(restShortcut.waitForExistence(timeout: 3))
        scrollIntoView(restShortcut, in: app)
        restShortcut.tap()
        let logRest = app.buttons["confirmRestDayButton"]
        XCTAssertTrue(logRest.waitForExistence(timeout: 3))
        logRest.tap()

        XCTAssertTrue(app.staticTexts["Recovery logged for today."].waitForExistence(timeout: 3))
        XCTAssertEqual(action.label, "View daily quests")
        action.tap()
        XCTAssertTrue(app.staticTexts["Quest Board"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["questComplete-Drink 2L water"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testTodayOpensMissedTrainingReportFromWeeklyProgress() {
        let app = launchApp()
        let report = app.buttons["dashboardReportMissedTraining"]
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        scrollIntoView(report, in: app)
        report.tap()

        XCTAssertTrue(app.staticTexts["Penalty Report"].waitForExistence(timeout: 3))
        app.buttons["submitPenaltyButton"].tap()
        let confirm = app.alerts["Apply penalty?"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.buttons["Cancel"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["dashboardPenaltyCard"].exists)
        app.buttons["submitPenaltyButton"].tap()
        confirm.buttons["Apply penalty"].tap()
        let debt = app.descendants(matching: .any)["dashboardPenaltyCard"]
        XCTAssertTrue(debt.waitForExistence(timeout: 3))
        XCTAssertTrue(debt.label.contains("1"))
    }

    @MainActor
    func testCardioRequiresDistanceAndSavesExactMinutes() {
        let app = launchApp()
        let logCardio = app.buttons["dashboardLogCardio"]
        XCTAssertTrue(logCardio.waitForExistence(timeout: 3))
        scrollIntoView(logCardio, in: app)
        logCardio.tap()

        let saveCardio = app.buttons["saveCardioButton"]
        XCTAssertTrue(saveCardio.waitForExistence(timeout: 3))

        let duration = app.textFields["cardioInput-duration"]
        scrollIntoView(duration, in: app)
        duration.tap()
        duration.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue + "24")
        app.buttons["Done"].tap()

        saveCardio.tap()
        XCTAssertTrue(app.staticTexts["Enter the distance you covered."].waitForExistence(timeout: 3))

        let distance = app.textFields["cardioInput-distance"]
        scrollIntoView(distance, in: app)
        distance.tap()
        distance.typeText("3")
        app.buttons["Done"].tap()
        saveCardio.tap()

        XCTAssertTrue(app.buttons["cardioReturnButton"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Running · 24 min"].exists)
    }

    @MainActor
    func testCardioActivityChangeAllowsSavingEllipticalWithoutDistance() {
        let app = launchApp()
        let shortcut = app.buttons["dashboardLogCardio"]
        XCTAssertTrue(shortcut.waitForExistence(timeout: 5))
        scrollIntoView(shortcut, in: app)
        shortcut.tap()

        let picker = app.buttons["cardioActivityPicker"]
        XCTAssertTrue(picker.waitForExistence(timeout: 3))
        XCTAssertTrue(app.textFields["cardioInput-distance"].exists)
        picker.tap()
        let elliptical = app.buttons["Elliptical"]
        XCTAssertTrue(elliptical.waitForExistence(timeout: 3))
        elliptical.tap()
        XCTAssertTrue(app.textFields["cardioInput-distance"].waitForNonExistence(timeout: 3))
        app.buttons["saveCardioButton"].tap()
        XCTAssertTrue(app.buttons["cardioReturnButton"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Elliptical · 30 min"].exists)
    }

    @MainActor
    func testTodayAndWorkoutActionsScaleWithAccessibilityTextSize() throws {
        let app = launchApp(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let today = app.buttons["todayPrimaryAction"]
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        scrollIntoView(today, in: app)
        XCTAssertTrue(today.isHittable)
        XCTAssertGreaterThan(today.frame.height, 52)
        try saveAuditScreenshot(named: "13-today-accessibility-text")
        today.tap()

        let logSet = app.buttons["completeSetButton"]
        XCTAssertTrue(logSet.waitForExistence(timeout: 3))
        XCTAssertTrue(logSet.isHittable)
        try saveAuditScreenshot(named: "14-workout-accessibility-text")
    }

    @MainActor
    func testCalendarAndProfileSettingsRemainReachableAtLargestTextSize() {
        let app = launchApp(arguments: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.buttons["History"].tap()
        let jumpToToday = app.buttons["Jump to today"]
        XCTAssertTrue(jumpToToday.waitForExistence(timeout: 3))
        scrollIntoView(jumpToToday, in: app)
        XCTAssertTrue(jumpToToday.isHittable)
        jumpToToday.tap()

        XCTAssertTrue(openSettings(in: app))
        let export = app.buttons["Export Progress"]
        XCTAssertTrue(export.waitForExistence(timeout: 3))
        scrollIntoView(export, in: app)
        XCTAssertTrue(export.isHittable)
    }

    /// Drives a full workout through the bottom action and checks the completion report.
    @MainActor
    func testCompletingWorkoutThroughSetDockShowsGateClearedReport() throws {
        let app = launchApp()

        app.buttons["History"].tap()
        app.segmentedControls["historyPresentationPicker"].buttons["Timeline"].tap()

        app.buttons["Training"].tap()
        let enterGate = app.buttons["enterCurrentGateButton"]
        XCTAssertTrue(enterGate.waitForExistence(timeout: 3))
        enterGate.tap()

        XCTAssertTrue(app.buttons["Exit workout"].waitForExistence(timeout: 3))
        let completeSet = app.buttons["completeSetButton"]
        let nextExercise = app.buttons["nextExerciseButton"]
        let dockFinish = app.buttons["dockFinishButton"]
        let setsPerExercise = [3, 4, 3, 3, 3, 3]
        for (index, count) in setsPerExercise.enumerated() {
            for set in 1 ... count {
                let heading = "Set \(set) of \(count)"
                let currentSet = app.staticTexts.matching(NSPredicate(
                    format: "identifier == %@ AND label == %@", "workoutCurrentSet", heading
                )).firstMatch
                XCTAssertTrue(currentSet.waitForExistence(timeout: 8), "Exercise \(index + 1) should show \(heading)")
                XCTAssertTrue(completeSet.waitForExistence(timeout: 5))
                completeSet.tap()
                if index == 1, set == 1 {
                    try saveAuditScreenshot(named: "08-workout-in-progress")
                }
            }
            if index < setsPerExercise.count - 1 {
                XCTAssertTrue(nextExercise.waitForExistence(timeout: 5))
                nextExercise.tap()
            }
        }
        XCTAssertTrue(dockFinish.waitForExistence(timeout: 5))
        dockFinish.tap()

        let completeAlertButton = app.alerts["Finish workout?"].buttons["Save workout"]
        XCTAssertTrue(completeAlertButton.waitForExistence(timeout: 3))
        completeAlertButton.tap()

        let returnButton = app.buttons["returnToTrainingButton"]
        XCTAssertTrue(returnButton.waitForExistence(timeout: 5))
        let totalSets = setsPerExercise.reduce(0, +)
        let savedSets = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(totalSets) sets logged")).firstMatch
        XCTAssertTrue(savedSets.waitForExistence(timeout: 5))
        try saveAuditScreenshot(named: "09-gate-cleared")
        returnButton.tap()

        XCTAssertTrue(app.staticTexts["Training Protocols"].waitForExistence(timeout: 5))
        let schedule = app.buttons["trainingSchedule"]
        scrollIntoView(schedule, in: app)
        schedule.tap()
        XCTAssertTrue(app.buttons["trainingProtocol-2"].waitForExistence(timeout: 3))

        app.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["Training logged today"].waitForExistence(timeout: 3))
        try saveAuditScreenshot(named: "10-dashboard-after-workout")

        app.buttons["todayPrimaryAction"].tap()
        XCTAssertTrue(app.staticTexts["History Archive"].waitForExistence(timeout: 3))
        let summary = app.descendants(matching: .any)["historySelectedDay"]
        let date = Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide))
        XCTAssertTrue(summary.staticTexts[date].waitForExistence(timeout: 3))
        try saveAuditScreenshot(named: "11-history-after-workout")

        let workout = summary.buttons.firstMatch
        scrollIntoView(workout, in: app)
        workout.tap()
        let edit = app.buttons["editLoggedSetsButton"]
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        scrollIntoView(edit, in: app)
        edit.tap()

        let reps = app.textFields["Chest press on machine, Set 1, Reps"]
        XCTAssertTrue(reps.waitForExistence(timeout: 3))
        scrollIntoView(reps, in: app)
        replaceText(in: reps, with: "11")
        let keyboardDone = app.buttons["Done"]
        if keyboardDone.isHittable {
            keyboardDone.tap()
        }
        app.buttons["Save correction"].tap()
        let correctionApplied = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Correction applied")).firstMatch
        XCTAssertTrue(correctionApplied.waitForExistence(timeout: 3))
        let correctedSet = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label ENDSWITH %@", "historySet-", "• 11 reps")).firstMatch
        XCTAssertTrue(correctedSet.waitForExistence(timeout: 3))
        let setIdentifier = correctedSet.identifier

        app.navigationBars.buttons.firstMatch.tap()
        showHistoryTimeline(in: app)
        let correction = timelineEntry(withPrefix: "system-", in: app)
        XCTAssertTrue(correction.waitForExistence(timeout: 3))
        rollBack(correction, in: app)
        XCTAssertTrue(correction.waitForExistence(timeout: 3))

        let training = timelineEntry(withPrefix: "strength-", in: app)
        XCTAssertTrue(training.waitForExistence(timeout: 3))
        scrollIntoView(training, in: app)
        training.tap()
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        let original = app.staticTexts[setIdentifier]
        XCTAssertTrue(original.waitForExistence(timeout: 3))
        XCTAssertTrue(original.label.hasSuffix("• 10 reps"))
        app.navigationBars.buttons.firstMatch.tap()

        rollBack(training, in: app)
        app.buttons["Today"].tap()
        let nextWorkout = app.buttons["todayPrimaryAction"]
        XCTAssertTrue(nextWorkout.waitForExistence(timeout: 3))
        XCTAssertEqual(nextWorkout.label, "Start workout")
    }

    @MainActor
    func testCompletingQuestFromBoardMarksItDone() throws {
        let app = launchApp()

        app.buttons["Quests"].tap()
        XCTAssertTrue(app.staticTexts["Quest Board"].waitForExistence(timeout: 3))
        let completeButton = app.buttons["questComplete-Drink 2L water"]
        XCTAssertTrue(completeButton.waitForExistence(timeout: 3))
        completeButton.tap()
        XCTAssertTrue(completeButton.waitForNonExistence(timeout: 3))
        let completed = app.buttons["questCompletedDisclosure"]
        XCTAssertTrue(completed.waitForExistence(timeout: 3))
        let board = app.scrollViews.firstMatch
        for _ in 0 ..< 6 where !completed.isHittable {
            board.swipeUp()
        }
        XCTAssertTrue(completed.isHittable, "The completed-quests header should be reachable")
        completed.tap()
        let status = app.staticTexts["questCompletionStatus-Drink 2L water"]
        XCTAssertTrue(status.waitForExistence(timeout: 5), "The completed quest should appear when the section expands")
        XCTAssertEqual(status.label, "Completed today")
        completed.tap()
        XCTAssertTrue(status.waitForNonExistence(timeout: 3))
        try saveAuditScreenshot(named: "12-quest-completed")
    }

    @MainActor
    func testScreenshotAuditMainScreens() throws {
        let outputPath = ProcessInfo.processInfo.environment["SHADOWFIT_SCREENSHOT_DIR"] ?? "/private/tmp/shadowfit-ui-audit"

        let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

        let app = launchApp()
        XCTAssertTrue(app.staticTexts["Today"].waitForExistence(timeout: 5))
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

        app.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["Today"].waitForExistence(timeout: 3))
        let rewardCard = app.buttons["dashboardRewardTokensCard"]
        XCTAssertTrue(rewardCard.waitForExistence(timeout: 3))
        scrollIntoView(rewardCard, in: app)
        rewardCard.tap()
        XCTAssertTrue(app.staticTexts["Token Exchange"].waitForExistence(timeout: 3))
        try saveScreenshot(named: "06-rewards", to: outputURL)
    }

    @MainActor
    func testLaunchPerformance() {
        preparePortrait()
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            let app = XCUIApplication()
            app.launchArguments = ["-ui-testing"]
            app.launch()
        }
    }

    @MainActor
    func testRedeemingRewardUpdatesBalanceAndRecordsTheSpend() {
        let app = launchApp(arguments: ["-ui-test-reward-balance"])
        let rewards = app.buttons["dashboardRewardTokensCard"]
        XCTAssertTrue(rewards.waitForExistence(timeout: 5))
        scrollIntoView(rewards, in: app)
        rewards.tap()
        let balance = app.descendants(matching: .any)["rewardTokenBalance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 3))
        XCTAssertTrue(balance.label.contains("4 tokens"))
        let redeem = app.buttons["Redeem Coffee Shop Session for 3 tokens"]
        scrollIntoView(redeem, in: app)
        redeem.tap()
        app.buttons["Redeem for 3 tokens"].tap()

        XCTAssertTrue(balance.label.contains("1 token"))
        app.segmentedControls["rewardTokenSectionPicker"].buttons["History"].tap()
        let spend = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "rewardTokenHistoryRow-", "Coffee Shop Session")).firstMatch
        XCTAssertTrue(spend.waitForExistence(timeout: 3))
    }

    @MainActor
    func testResetRequiresExactConfirmationAndClearsProfileProgress() {
        let app = launchApp(arguments: ["-ui-test-reward-balance"])
        XCTAssertTrue(openSettings(in: app))
        let reset = app.buttons["openResetProgressButton"]
        XCTAssertTrue(reset.waitForExistence(timeout: 3))
        scrollIntoView(reset, in: app)
        reset.tap()

        let confirm = app.buttons["confirmResetProgressButton"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        XCTAssertFalse(confirm.isEnabled)
        let input = app.textFields["resetProgressConfirmationField"]
        replaceText(in: input, with: "RESE")
        XCTAssertFalse(confirm.isEnabled)
        input.typeText("T")
        XCTAssertTrue(confirm.isEnabled)
        input.typeText(XCUIKeyboardKey.return.rawValue)
        scrollIntoView(confirm, in: app)
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["0 lifetime XP"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testImportOpensFilePickerAndCanBeCancelled() {
        launchFiles()
        let app = launchApp()
        XCTAssertTrue(openSettings(in: app))
        let importButton = app.buttons["importProgressButton"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 3))
        scrollIntoView(importButton, in: app)
        importButton.tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 20), "The system file importer should show its Cancel action")
        cancel.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func launchFiles() {
        XCUIApplication(bundleIdentifier: "com.apple.DocumentsApp").launch()
    }

    @MainActor
    private func openSettings(in app: XCUIApplication) -> Bool {
        app.buttons["Profile"].tap()
        let settings = app.buttons["profileSettingsButton"]
        guard settings.waitForExistence(timeout: 3) else { return false }
        settings.tap()
        return app.navigationBars["Settings"].waitForExistence(timeout: 3)
    }

    @MainActor
    private func replaceText(in field: XCUIElement, with text: String) {
        field.tap()
        let current = field.value as? String ?? ""
        let delete = field.placeholderValue == current ? "" : String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count)
        field.typeText(delete + text)
    }

    @MainActor
    private func showHistoryTimeline(in app: XCUIApplication) {
        let timeline = app.segmentedControls["historyPresentationPicker"].buttons["Timeline"]
        for _ in 0 ..< 4 where !timeline.isHittable {
            app.swipeDown()
        }
        timeline.tap()
    }

    @MainActor
    private func timelineEntry(withPrefix prefix: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "historyTimelineEntry-\(prefix)")).firstMatch
    }

    @MainActor
    private func rollBack(_ entry: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(entry.waitForExistence(timeout: 3))
        scrollIntoView(entry, in: app)
        entry.press(forDuration: 1)
        app.buttons["Rollback"].tap()
        let confirm = app.alerts["Rollback history entry?"].buttons["Rollback"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 3))
    }

    /// Launches against a fresh in-memory store so tests never depend on (or mutate) real data.
    @MainActor
    private func launchApp(arguments: [String] = [], sessionID: UUID? = nil) -> XCUIApplication {
        preparePortrait()
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + arguments
        if let sessionID {
            app.launchEnvironment["SOLO_LEVELING_TEST_SESSION"] = sessionID.uuidString
        }
        app.launch()
        addUIInterruptionMonitor(withDescription: "Notification permission") { alert in
            let dismiss = alert.buttons["Don’t Allow"]
            if dismiss.exists {
                dismiss.tap()
                return true
            }
            return false
        }
        return app
    }

    @MainActor
    private func preparePortrait() {
        // The launch screenshots also run in landscape. These flows use the portrait layout.
        let device = XCUIDevice.shared
        if device.orientation != .portrait {
            device.orientation = .portrait
        }
    }

    /// Scrolls the main content until the element sits in the upper part of the screen,
    /// clear of the floating tab bar and bottom docks.
    @MainActor
    private func scrollIntoView(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) {
        var swipes = 0
        while swipes < maxSwipes, element.exists, element.frame.midY > app.frame.height * 0.62 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38))
            start.press(forDuration: 0.05, thenDragTo: end)
            swipes += 1
        }
    }

    @MainActor
    private func saveScreenshot(named name: String, to directory: URL) throws {
        let screenshot = XCUIScreen.main.screenshot()
        let url = directory.appendingPathComponent("\(name).png")
        try screenshot.pngRepresentation.write(to: url)
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func saveAuditScreenshot(named name: String) throws {
        let outputPath = ProcessInfo.processInfo.environment["SHADOWFIT_SCREENSHOT_DIR"] ?? "/private/tmp/shadowfit-ui-audit"
        let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        try saveScreenshot(named: name, to: outputURL)
    }
}
