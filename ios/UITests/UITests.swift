import XCTest

final class UITests: XCTestCase {
    @MainActor private func demo(_ more: String...) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo"] + more
        app.launch()
        waitForAButton(app, seconds: 180)
        XCTAssertTrue(canPlay(app), "the demo career never became playable")
        return app
    }

    @MainActor private func canPlay(_ app: XCUIApplication) -> Bool { app.buttons["next"].firstMatch.exists && app.buttons["next"].firstMatch.isEnabled }

    /// Waits until the game is ready for the next press: play, or Continue after a block of matches.
    @MainActor private func waitForAButton(_ app: XCUIApplication, seconds: TimeInterval) {
        let end = Date.now.addingTimeInterval(seconds)
        while !canPlay(app), !app.buttons["Continue"].exists {
            guard Date.now < end else { return XCTFail("nothing to press") }
            RunLoop.current.run(until: .now + 0.2)
        }
    }

    @MainActor func testTheDemoCareerPlaysTenMatches() {
        let app = demo(), next = app.descendants(matching: .any)["next-match"].firstMatch
        var played = 0, presses = 0
        while played < 10 {
            presses += 1
            XCTAssertLessThan(presses, 20, "stuck after \(played) matches")
            if canPlay(app) {
                let match = next.label
                app.buttons["next"].firstMatch.tap()
                wait(for: [expectation(for: NSPredicate(format: "label != %@", match), evaluatedWith: next)], timeout: 30)
                played += 1
            } else {
                app.buttons["Continue"].tap()   // the review between two blocks of matches
                XCTAssertTrue(app.buttons["Continue"].waitForNonExistence(timeout: 30))
            }
            waitForAButton(app, seconds: 30)
        }
    }

    @MainActor func testTheSeasonScreen() throws { try seasonScreen("season", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheSeasonScreenAtTheLargestTextSize() throws { try seasonScreen("season-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    /// Every match and place has its own full text for VoiceOver. With SHOTS set to a folder, it also leaves pictures there, what VoiceOver reads, and what Apple's accessibility check says.
    @MainActor private func seasonScreen(_ name: String, size: String) throws {
        let app = demo("-UIPreferredContentSizeCategoryName", size)
        continueAfterFailure = true   // the pictures help to see what is wrong
        let shots = ProcessInfo.processInfo.environment["SHOTS"].map { URL(filePath: $0) }
        func shoot(_ part: String) throws { if let shots { try XCUIScreen.main.screenshot().pngRepresentation.write(to: shots.appending(path: "\(name)-\(part).png")) } }
        func rows(_ id: String) -> [XCUIElement] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex }

        let expected = [("last-match", 1, "^Last match, .+, .+\\. .+ \\d+, .+ \\d+"), ("recent-match", 4, "^(Won|Drew|Lost) \\d+ to \\d+ against .+\\. .+\\. (Your rating [\\d.]+|No rating)$"),
                        ("table-row", 5, "^Number \\d+, .+, \\d+ points, goal difference [+-]?\\d+(\\. Your club)?$")]
        for (id, count, pattern) in expected {
            let found = rows(id)
            XCTAssertEqual(found.count, count, id)
            for row in found {
                XCTAssertNotNil(row.label.range(of: pattern, options: .regularExpression), row.label)
            }
        }
        XCTAssertTrue(app.descendants(matching: .any)["focus"].firstMatch.exists)

        if let shots { try app.scrollViews.firstMatch.debugDescription.write(to: shots.appending(path: "\(name).txt"), atomically: true, encoding: .utf8) }
        RunLoop.current.run(until: .now + 5)   // the club logos arrive
        try shoot("top")
        func scroll(_ points: CGFloat) {
            let from = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.75))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 300, thenHoldForDuration: 0.4)
            RunLoop.current.run(until: .now + 1.5)
        }
        scroll(246)   // the mockup is scrolled 236 points; a drag takes about 10 to start
        try shoot("scrolled")
        let focus = app.descendants(matching: .any)["focus"].firstMatch
        XCTAssertEqual(focus.value as? String, "Finishing")
        focus.tap()
        app.buttons["Passing"].firstMatch.tap()
        app.buttons["Vision"].firstMatch.tap()
        wait(for: [expectation(for: NSPredicate(format: "value == 'Vision'"), evaluatedWith: focus)], timeout: 10)
        guard shots != nil else { return }
        // the rest of the screen, to see that nothing is cut off
        let last = rows("table-row").last!
        for page in 1...9 {
            let done = last.frame.maxY < app.frame.maxY - 90
            if done { break }
            scroll(480)
            try shoot("page\(page)")
        }
        XCTAssertLessThan(last.frame.maxY, app.frame.maxY - 60, "the end of the table cannot be reached")
        try app.performAccessibilityAudit { issue in print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")"); return true }
    }

    @MainActor func testEveryTabShowsTheCareer() {
        let app = demo()
        for (tab, text) in [("Team", "Line-up"), ("League", "Table"), ("Career", "When you peak"), ("Season", "Recent matches")] {
            app.tabBars.buttons[tab].firstMatch.tap()
            XCTAssertTrue(app.staticTexts[text].firstMatch.waitForExistence(timeout: 30), tab + " is empty")
        }
        app.tabBars.buttons["Search"].firstMatch.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30), "there is no search field")
        field.tap()
        field.typeText("Arsenal")
        XCTAssertTrue(app.staticTexts["Clubs"].firstMatch.waitForExistence(timeout: 30), "searching finds nothing")
    }
}
