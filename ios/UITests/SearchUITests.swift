import XCTest

/// The Search tab and the pages behind it, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each there, a screen at a time, and what Apple's accessibility check says.
final class SearchUITests: XCTestCase {
    @MainActor func testSearch() throws { try search("search", size: "UICTContentSizeCategoryL") }
    @MainActor func testSearchAtTheLargestTextSize() throws { try search("search-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor private func search(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "search", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch, title = app.descendants(matching: .any)["page-title"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)

        func link(_ name: String) -> XCUIElement { app.buttons["link-" + name].firstMatch }
        func open(_ name: String, _ label: String) {
            let row = link(name)
            XCTAssertTrue(row.waitForExistence(timeout: 20), "no \(name)")
            XCTAssertNotNil(row.label.range(of: "^\(label)$", options: .regularExpression), row.label)
            for _ in 0..<40 where !row.isHittable || row.frame.midY > app.frame.maxY - 170 || row.frame.midY < 110 { drag(app, row.frame.midY < 110 ? -200 : 200) }
            row.tap()
        }
        func shows(_ label: String) { wait(for: [expectation(for: NSPredicate(format: "exists == true AND label BEGINSWITH %@", label), evaluatedWith: title)], timeout: 20) }
        func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

        // browse
        XCTAssertTrue(link("England").waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["324 clubs across 16 divisions"].exists)
        try shoot(app, name + "-browse")
        open("England", "England, Premier League down to League Two")
        shows("England")
        XCTAssertTrue(app.staticTexts["League Two"].firstMatch.waitForExistence(timeout: 10))
        try shoot(app, name + "-england", pages: 3)
        toTop(app)
        back()

        // a player, his club, and a team-mate from there
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText("saka\n")
        XCTAssertTrue(link("Bukayo Saka").waitForExistence(timeout: 20))
        try shoot(app, name + "-results")
        toTop(app)
        open("Bukayo Saka", "Bukayo Saka, Right winger, [^,]+, age \\d+, overall \\d+")
        shows("Bukayo Saka, Right winger, Age ")
        // his name goes into the bar once the title has scrolled away, and out again
        let bar = app.descendants(matching: .any)["bar-title"].firstMatch
        XCTAssertFalse(bar.exists, "the name is there twice")
        for _ in 0..<4 where !bar.exists { drag(app, 200) }
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        XCTAssertEqual(bar.label, "Bukayo Saka")
        XCTAssertLessThan(title.frame.minY, 60, "the name is there twice")
        toTop(app)
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
        try shoot(app, name + "-player")
        toTop(app)
        let club = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'link-'")).firstMatch.identifier.dropFirst(5)
        open(String(club), "[^,]+, [^,]+")
        shows(String(club))
        XCTAssertTrue(app.staticTexts["Squad"].firstMatch.waitForExistence(timeout: 10))
        try shoot(app, name + "-club")
        toTop(app)
        back()
        shows("Bukayo Saka")
        back()

        // nothing found, then the player himself
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "zzzz\n")
        XCTAssertTrue(app.staticTexts["No players or clubs match that."].waitForExistence(timeout: 10))
        try shoot(app, name + "-none")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "test kid\n")
        open("Test Kid (you)", "Test Kid \\(you\\), Striker, .+")
        shows("Test Kid")
    }

    @MainActor private func toTop(_ app: XCUIApplication) { for _ in 0..<14 { drag(app, -500, speed: 2500) } }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat, speed: CGFloat = 900) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // not the left edge, which goes back a page, nor the right, which grabs the scroll bar
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: .init(speed), thenHoldForDuration: 0.2)
    }

    /// Pictures from the top to the end, and Apple's own check of the first screen.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, pages: Int = 30) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        RunLoop.current.run(until: .now + 4)   // the club logos arrive
        do { try app.performAccessibilityAudit { issue in print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")"); return true } }
        catch { print("AUDIT \(name): did not finish, \(error.localizedDescription)") }
        let mark = app.scrollViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'link-' OR identifier == 'page-title'")).firstMatch
        for page in 1...pages {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            let before = mark.exists ? mark.frame.minY : 0
            drag(app, 480, speed: 300)   // slowly, or it glides on and leaves a gap between two pictures
            RunLoop.current.run(until: .now + 1)
            if !mark.exists || abs(mark.frame.minY - before) < 120 { break }   // at the end the bars below still grow and shrink, which moves the page a little
        }
    }
}
