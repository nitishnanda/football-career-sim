import XCTest

/// The two looks: the same parts in both, chosen in the menu and kept on the phone. And the bar with the next match, which makes way for the block that says the same.
/// With SHOTS set to a folder it also leaves pictures there of the Season tab and the report after a win and after a defeat, in both looks.
final class LookUITests: XCTestCase {
    private static let usual = "UICTContentSizeCategoryL", largest = "UICTContentSizeCategoryAccessibilityXXXL"

    @MainActor func testBothLooksShowTheSame() throws { try compare("look", size: Self.usual) }
    @MainActor func testBothLooksShowTheSameAtTheLargestTextSize() throws { try compare("look-largest", size: Self.largest) }

    @MainActor private func compare(_ name: String, size: String) throws {
        let bold = try season(name + "-bold", look: "Bold", size: size), clean = try season(name + "-clean", look: "Clean", size: size)
        XCTAssertGreaterThan(bold.count, 60)
        XCTAssertTrue(bold.contains("blk: Skip ahead"), "the block has no Skip ahead")
        XCTAssertEqual(bold, clean)
    }

    /// Plays until he has won and lost a match he played in, and returns what the Season tab and the report say each time.
    @MainActor private func season(_ name: String, look: String, size: String) throws -> [String] {
        let app = launch(["-look", look], size: size), last = app.buttons["last-match"].firstMatch, play = app.buttons["next"].firstMatch
        var said: [String] = [], missing: Set<String> = ["win", "loss"]
        for _ in 0..<40 where !missing.isEmpty {
            if app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
            wait(for: [expectation(for: NSPredicate(format: "exists == true AND isEnabled == true"), evaluatedWith: play)], timeout: 30)
            if let result = result(app, last), missing.contains(result) {
                missing.remove(result)
                said += labels(app)
                try shoot(app, name + "-season-" + result, from: any(app, "me"), pages: size == Self.usual ? 8 : 30)
                reach(app, last)
                last.tap()
                XCTAssertTrue(any(app, "score").waitForExistence(timeout: 20))
                XCTAssertTrue(any(app, "touch-map").waitForExistence(timeout: 10))
                said += labels(app)
                try shoot(app, name + "-report-" + result, from: any(app, "page-title"), pages: size == Self.usual ? 6 : 30)
                app.navigationBars.buttons.element(boundBy: 0).tap()
                XCTAssertTrue(any(app, "page-title").waitForNonExistence(timeout: 10))
                for _ in 0..<40 where any(app, "me").frame.minY < 60 { drag(app, -480) }
                if missing.isEmpty { break }
            }
            if !play.isHittable { reach(app, play) }   // the one in the bar will do
            play.tap()
            RunLoop.current.run(until: .now + 1)
        }
        XCTAssertEqual(missing, [], "never seen")
        return said
    }

    @MainActor private func result(_ app: XCUIApplication, _ last: XCUIElement) -> String? {
        let text = last.label, club = any(app, "me").label.components(separatedBy: ", ").dropLast(2).last ?? ""
        guard text.contains("Your rating"), let score = text.firstMatch(of: /\. (.+?) (\d+), (.+?) (\d+)\./)?.output, let home = Int(score.2), let away = Int(score.4), home != away else { return nil }
        let clubs = any(app, "me").label
        guard clubs.contains(score.1) || clubs.contains(score.3), !club.isEmpty else { return nil }   // his country's matches have no club of his
        return (home > away) == clubs.contains(score.1) ? "win" : "loss"
    }

    /// What every part of the page says, in order. Not the bar above the tabs: it drops Skip ahead whenever scrolling has shrunk the tab bar.
    @MainActor private func labels(_ app: XCUIApplication) -> [String] {
        let ids = ["me", "next", "blk", "last-match", "mail", "rating", "season-about", "season-row", "table-row", "focus", "recent-match", "score", "event", "my-stat", "my-rating", "side", "best", "touch-map"]
        return ids.flatMap { id in app.scrollViews.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex.map { id + ": " + $0.label } }
    }

    @MainActor func testTheLookIsChosenInTheMenuAndKept() {
        var app = launch([], size: Self.usual)
        choose(app, "Clean")
        app.terminate()
        app = launch(["-career", "saved"], size: Self.usual)
        open(app)
        XCTAssertTrue(app.buttons["Clean"].firstMatch.isSelected, "the look was not kept")
        app.buttons["Bold"].firstMatch.tap()
        open(app)
        XCTAssertTrue(app.buttons["Bold"].firstMatch.isSelected)
    }

    @MainActor private func open(_ app: XCUIApplication) {
        app.buttons["Your player and settings"].firstMatch.tap()
        let look = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Look'")).firstMatch
        XCTAssertTrue(look.waitForExistence(timeout: 5))
        look.tap()
        XCTAssertTrue(app.buttons["Clean"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor private func choose(_ app: XCUIApplication, _ look: String) { open(app); app.buttons[look].firstMatch.tap(); RunLoop.current.run(until: .now + 1) }

    /// The bar is there when the block is not: further down the page, on another page and on the other tabs.
    @MainActor func testTheBarMakesWayForTheBlock() {
        let app = launch([], size: Self.usual), bar = any(app, "next-match"), block = app.buttons.matching(NSPredicate(format: "identifier == 'next' AND label BEGINSWITH 'Play next match: '")).firstMatch
        XCTAssertTrue(block.isHittable)
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "the same match twice")
        for _ in 0..<3 { drag(app, 480) }
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "no way to play from further down")
        for _ in 0..<6 { drag(app, -480) }
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
        app.tabBars.buttons["Team"].firstMatch.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "no way to play from another tab")
        app.tabBars.buttons["Season"].firstMatch.tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
        app.buttons["last-match"].firstMatch.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "no way to play from a report")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 10))
    }

    // MARK: - Helpers

    @MainActor private func launch(_ options: [String], size: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication(), play = app.buttons["next"].firstMatch
        app.launchArguments = ["-demo", "-UIPreferredContentSizeCategoryName", size] + options
        app.launch()
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)
        return app
    }

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<60 {
            let middle = min(max(element.frame.midY, element.frame.minY + 60), element.frame.maxY)
            if middle > 130, middle < app.frame.maxY - 150, element.isHittable { return }
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 400))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // away from the edges, which go back a page or grab the scroll bar
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 500, thenHoldForDuration: 0.3)
    }

    /// A screen at a time, until the page ends.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, from top: XCUIElement, pages: Int) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        for _ in 0..<40 where top.frame.minY < 60 { drag(app, -480) }
        drag(app, -480)   // to the very top
        RunLoop.current.run(until: .now + 2)   // the club logos arrive
        for page in 1...pages {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            let before = top.frame.minY
            drag(app, 520)
            RunLoop.current.run(until: .now + 1)
            if abs(top.frame.minY - before) < 60 { break }
        }
    }
}
