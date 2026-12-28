import XCTest

@MainActor
final class LandingUITests: XCTestCase {
    private func launch(_ args: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-landing"] + args
        app.launch()
        return app
    }

    func testEmptyAndSkip() {
        let app = launch(["-career", "none"])
        let skip = app.buttons["skip-intro"]
        XCTAssertTrue(skip.waitForExistence(timeout: 8))
        skip.tap()
        XCTAssertTrue(app.buttons["new"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["active-save"].exists)
        XCTAssertFalse(app.buttons["resume"].exists)
        app.buttons["new"].tap()
        let name = app.textFields["name"]
        XCTAssertTrue(name.waitForExistence(timeout: 8))
        name.tap()
        name.typeText("Sam Jones\n")
        app.buttons["Start career"].tap()
        XCTAssertTrue(app.buttons["Next year"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["match-ball"].exists)
    }

    func testSavedBallAndContinue() {
        let app = launch()
        let card = app.buttons["active-save"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        XCTAssertTrue(card.label.contains("Test Kid"))
        XCTAssertTrue(card.label.contains("OVR"))
        XCTAssertEqual(app.buttons.matching(identifier: "match-ball").count, 1)
        let ball = app.buttons["match-ball"]
        let start = ball.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.06, thenDragTo: app.buttons["new"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(app.buttons["resume"].isHittable)
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertFalse(app.sheets.firstMatch.exists)
        ball.tap()
        XCTAssertTrue(ball.wait(for: \.isHittable, toEqual: true, timeout: 4))
        app.buttons["resume"].tap()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(ball.exists)
    }

    func testLargestTextAndReplacement() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let card = app.buttons["active-save"]
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        let ball = app.buttons["match-ball"]
        XCTAssertLessThanOrEqual(ball.frame.maxY, card.frame.minY + 1)
        let new = app.buttons["new"]
        for _ in 0..<4 where !new.isHittable { app.swipeUp() }
        XCTAssertTrue(new.isHittable)
        new.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 4))
        let alert = app.alerts.firstMatch
        let cancel = alert.buttons["Cancel"]
        for _ in 0..<8 where !cancel.isHittable { alert.swipeUp() }
        cancel.tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        XCTAssertTrue(card.exists)
    }
}
