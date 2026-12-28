import XCTest

/// The match report: opened from the last match and from an older one, every part of it, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each part there, a screen at a time, and what Apple's accessibility check says.
final class MatchUITests: XCTestCase {
    @MainActor func testTheMatchReport() throws { try report("match", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheMatchReportAtTheLargestTextSize() throws { try report("match-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor private func report(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)

        func all(_ id: String) -> [XCUIElement] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex }
        func check(_ id: String, _ count: ClosedRange<Int>, _ pattern: String) {
            let found = all(id).map(\.label)
            XCTAssertTrue(count.contains(found.count), "\(found.count) of \(id)")
            for label in found { XCTAssertNotNil(label.range(of: "^(\(pattern))$", options: .regularExpression), label) }
        }
        let title = app.descendants(matching: .any)["page-title"].firstMatch, score = app.descendants(matching: .any)["score"].firstMatch

        // from the last match
        let last = try XCTUnwrap(all("last-match").first).label
        reach(app, app.buttons["last-match"].firstMatch)
        app.buttons["last-match"].firstMatch.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 20))
        XCTAssertTrue(score.waitForExistence(timeout: 10))
        func result(_ label: String) -> [String] { Array(label.components(separatedBy: ". ").dropFirst()) }
        XCTAssertEqual(result(last).starts(with: result(score.label)), true, "the report is of another match: \(last)")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))

        // from the list, with the matches further back behind a button
        let more = app.buttons["more-Recent matches"].firstMatch, before = all("recent-match").count
        XCTAssertEqual(before, 4)
        reach(app, more)
        more.tap()
        XCTAssertGreaterThan(all("recent-match").count, before)
        let rated = app.buttons.matching(NSPredicate(format: "identifier == 'recent-match' AND label CONTAINS 'Your rating'")).firstMatch, row = rated.label
        reach(app, rated)
        rated.tap()
        XCTAssertTrue(score.waitForExistence(timeout: 20))
        let numbers = try XCTUnwrap(row.firstMatch(of: /(\d+) to (\d+) against (.+?)\./)).output
        XCTAssertTrue(score.label.contains("\(numbers.3) \(numbers.2)"), "\(row) opened \(score.label)")
        continueAfterFailure = true   // the pictures help to see what is wrong

        XCTAssertTrue(app.staticTexts["Your match"].exists)
        check("my-stat", 3...7, "[A-Zx][A-Za-z ]+, .+")
        check("event", 0...20, "[\\d+]+ minutes?, (goal for .+, .+\\. \\d+ to \\d+|You .+)")
        check("side", 5...5, "(Impact|Shooting|Passing|Dribbling|Defending), [+−]\\d\\.\\d\\d")
        check("my-rating", 1...1, "Your rating, [\\d.]+")
        check("best", 1...1, "Best on the pitch: .+, [\\d.]+")
        XCTAssertLessThan(all("side").last?.frame.maxY ?? .infinity, all("best").first?.frame.minY ?? 0, "the best player is not under my rating")
        try shoot(app, name + "-overview")
        let adds = app.descendants(matching: .any)["adds-up"].firstMatch
        reach(app, adds)
        adds.tap()
        XCTAssertTrue(app.descendants(matching: .any)["sum"].firstMatch.waitForExistence(timeout: 5))
        check("sum", 7...8, "(Starting point|Standout game|Rating|.+ [+−]\\d\\.\\d\\d × \\d+% × [34]), .+")
        try shoot(app, name + "-adds-up", from: adds)

        show(app, "Line-ups")
        XCTAssertTrue(app.buttons["man"].firstMatch.waitForExistence(timeout: 5))
        check("man", 22...32, ".+, [A-Z][a-z -]+, rating [\\d.]+\\. .*[Oo]verall \\d+, \\d+ minutes?.*")
        XCTAssertEqual(all("man").filter { $0.label.contains("(you)") }.count, 1)
        try shoot(app, name + "-line-ups")

        show(app, "Stats")
        XCTAssertTrue(app.descendants(matching: .any)["stat"].firstMatch.waitForExistence(timeout: 5))
        check("stat", 7...7, "[A-Z][a-z ]+: .+ [\\d.%]+, .+ [\\d.%]+")
        try shoot(app, name + "-stats")

        // a player's page opens on top of the report
        show(app, "Line-ups")
        let man = app.buttons.matching(NSPredicate(format: "identifier == 'man'")).firstMatch, who = man.label.components(separatedBy: ", ")[0]
        reach(app, man)
        man.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'page-title' AND label BEGINSWITH %@", who)).firstMatch.waitForExistence(timeout: 20), "no page for \(who)")
    }

    @MainActor private func show(_ app: XCUIApplication, _ part: String) {
        for _ in 0..<60 where !app.buttons[part].isHittable || app.buttons[part].frame.minY < 110 { drag(app, -500) }
        app.buttons[part].tap()
    }

    /// Scrolls until the element is between the bars.
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<60 {
            let middle = element.frame.midY
            if middle > 150, middle < app.frame.maxY - 170, element.isHittable { return }
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 400))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat, speed: CGFloat = 900) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // away from the left edge, which goes back a page
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: .init(speed), thenHoldForDuration: 0.2)
    }

    /// The whole part, a screen at a time, or only what is on the screen when it is about one element.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, from element: XCUIElement? = nil) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        if let element { for _ in 0..<6 where element.frame.minY > 180 { drag(app, min(400, element.frame.minY - 130), speed: 300) } }   // the page may end first
        RunLoop.current.run(until: .now + 2)   // the club logos arrive
        if element == nil { try app.audit(name) }
        let title = app.descendants(matching: .any)["page-title"].firstMatch
        for page in 1...30 {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            let before = title.frame.minY
            drag(app, 480, speed: 300)
            RunLoop.current.run(until: .now + 1)
            if abs(title.frame.minY - before) < 120 { break }
        }
    }
}
