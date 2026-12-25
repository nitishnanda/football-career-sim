import XCTest

/// The Team tab: every part of it, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each part there, a screen at a time, and what Apple's accessibility check says.
final class TeamUITests: XCTestCase {
    @MainActor func testTheTeamScreen() throws { try teamScreen("team", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheTeamScreenAtTheLargestTextSize() throws { try teamScreen("team-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor private func teamScreen(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "team", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)
        continueAfterFailure = true   // the pictures help to see what is wrong

        func rows(_ id: String) -> [String] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex.map(\.label) }
        func check(_ id: String, _ count: ClosedRange<Int>, _ pattern: String) {
            let found = rows(id)
            XCTAssertTrue(count.contains(found.count), "\(found.count) of \(id)")
            for label in found { XCTAssertNotNil(label.range(of: "^(\(pattern))$", options: .regularExpression), label) }
        }
        func show(_ part: String) {
            for _ in 0..<40 where !app.buttons[part].isHittable || app.buttons[part].frame.minY < 100 { drag(app, -500) }
            app.buttons[part].tap()
        }

        check("spot", 1...1, "You start ahead of .+|.+ starts ahead of you")
        check("spot-row", 4...4, "(Overall|Average rating|Goals|Starts): .+ ([\\d.]+|none yet), .+ ([\\d.]+|none yet)")
        check("line-up", 11...11, "[A-Z][a-z -]+, .+, overall \\d+")
        check("squad-row", 7...7, ".+, [A-Z][a-z -]+, age \\d+, overall \\d+")
        try shoot(app, name + "-squad")
        let more = app.buttons["more-Squad"].firstMatch
        for _ in 0..<40 where more.frame.midY > app.frame.maxY - 160 { drag(app, 300) }
        let all = try XCTUnwrap(Int(more.label.filter(\.isNumber)), more.label)
        more.tap()
        XCTAssertEqual(rows("squad-row").count, all)
        XCTAssertEqual(rows("squad-row").filter { $0.contains("(you)") }.count, 1)
        for _ in 0..<80 where more.frame.midY > app.frame.maxY - 160 { drag(app, 480) }
        XCTAssertEqual(more.label, "Show fewer")
        more.tap()
        XCTAssertEqual(rows("squad-row").count, 7)

        show("Stats")
        for text in ["Top scorers", "Most assists", "The club"] { XCTAssertTrue(app.staticTexts[text].firstMatch.waitForExistence(timeout: 5), text) }
        try shoot(app, name + "-stats")

        show("Fixtures")
        XCTAssertTrue(app.staticTexts["Coming up"].firstMatch.waitForExistence(timeout: 5))
        check("coming-row", 5...5, ".+, (home|away)\\. .+")
        check("result-row", 1...7, "(Won|Drew|Lost) \\d+ to \\d+ against .+\\. (Home|Away), .+")
        try shoot(app, name + "-fixtures")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat, speed: CGFloat = 900) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: points > 0 ? 0.8 : 0.25))   // the edge, away from the buttons
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: .init(speed), thenHoldForDuration: 0.2)
    }

    @MainActor private func shoot(_ app: XCUIApplication, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        RunLoop.current.run(until: .now + 1)
        try app.performAccessibilityAudit { issue in print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")"); return true }
        let heading = app.scrollViews.firstMatch.staticTexts.firstMatch
        for page in 1...20 {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            let before = heading.frame.minY
            drag(app, 480, speed: 300)   // slowly, or it glides on and leaves a gap between two pictures
            RunLoop.current.run(until: .now + 1)
            if abs(heading.frame.minY - before) < 120 { break }   // at the end the bars below still grow and shrink, which moves the page a little
        }
    }
}
