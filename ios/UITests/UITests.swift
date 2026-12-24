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

    @MainActor func testEveryTabShowsTheCareer() {
        let app = demo()
        for (tab, text) in [("Team", "Line-up"), ("League", "Table"), ("Career", "When you peak"), ("Season", "Last match")] {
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
