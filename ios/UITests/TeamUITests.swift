import XCTest

/// The Team tab: every part of it, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each part there, a screen at a time, and what Apple's accessibility check says.
final class TeamUITests: XCTestCase {
    @MainActor func testTheTeamScreen() throws { try teamScreen("team", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheTeamScreenAtTheLargestTextSize() throws { try teamScreen("team-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor func testTheU18Team() throws { try youthTeam("u18-team", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheU18TeamAtTheLargestTextSize() throws { try youthTeam("u18-team-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    /// In the U18s: his own team first, every part of it, then the first team behind the switch.
    @MainActor private func youthTeam(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "team", "-until", "u18", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)
        continueAfterFailure = true

        func rows(_ id: String) -> [String] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex.map(\.label) }
        func show(_ part: String) {
            for _ in 0..<40 where !app.buttons[part].isHittable || app.buttons[part].frame.minY < 100 { drag(app, -500) }
            app.buttons[part].tap()
        }
        XCTAssertTrue(app.buttons["U18s"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["U18s"].isSelected)
        XCTAssertEqual(rows("line-up").filter { $0.contains("(you)") }.count, 1)
        XCTAssertEqual(rows("chance").count, 1)
        XCTAssertEqual(rows("target").count, 0)
        try shoot(app, name + "-squad")
        let everybody = squad(app)
        XCTAssertEqual(everybody.count, 21)
        XCTAssertTrue(everybody.contains { $0.contains(" game") }, "nobody's games are shown")
        show("Stats")
        XCTAssertTrue(app.staticTexts["Top scorers"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Board expects"].exists)
        try shoot(app, name + "-stats")
        show("Fixtures")
        XCTAssertTrue(app.staticTexts["Coming up"].firstMatch.waitForExistence(timeout: 5))
        for label in rows("coming-row") + rows("result-row") { XCTAssertNotNil(label.range(of: " U18", options: .literal), label) }
        try shoot(app, name + "-fixtures")
        show("First team")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'coming-row' AND NOT label CONTAINS 'U18'")).firstMatch.waitForExistence(timeout: 10))
        for label in rows("coming-row") + rows("result-row") { XCTAssertNil(label.range(of: " U18"), label) }
        show("Squad")
        XCTAssertTrue(app.staticTexts["You play for the U18s"].waitForExistence(timeout: 10))
        XCTAssertTrue(rows("line-up").filter { $0.contains("(you)") }.isEmpty)
        try shoot(app, name + "-first")
        XCTAssertFalse(squad(app).contains { $0.contains("(you)") })
    }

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
        check("spot-row", 4...4, "(Overall|Average rating|Goals a game|Assists a game): .+ ([\\d.]+|none yet), .+ ([\\d.]+|none yet)")
        check("chance", 1...1, "\\d+ percent chance to start the next match\\. (Starter|Rotation|Squad player|Suspended|Injured, \\d+ matchdays? out)(\\. .+ is ahead of you: (\\d+ to your \\d+|the manager picks him for now))?")
        check("opponent", 1...1, "Next match: .+, (Home|Away|Neutral ground), .+")
        check("trust", 1...1, "Manager trust: (Full trust|Trusts you off the bench|Key man|Trusted|Neutral|Doubtful), \\d+ out of 100")
        check("target", 1...1, "Board target: .+\\. \\d+(st|nd|rd|th), (\\d+ points? (behind|clear of|inside|from) .+|level on points with .+)")
        check("line-up", 11...11, "[A-Z][a-z -]+, .+, overall \\d+")
        try shoot(app, name + "-squad")
        let opponent = app.buttons["opponent"].firstMatch
        for _ in 0..<40 where opponent.frame.minY < 100 { drag(app, -500) }
        XCTAssertTrue(app.page(behind: opponent).hasPrefix(opponent.label.dropFirst(12).components(separatedBy: ", ")[0] + ", "), opponent.label)
        let spot = app.descendants(matching: .any)["spot"].firstMatch, tall = name.hasSuffix("largest"), men = spot.label.components(separatedBy: spot.label.contains(" starts ahead of ") ? " starts ahead of " : " start ahead of ")
        for (man, along) in zip(men, [0.15, 0.85]) {
            let title = app.page(behind: spot, at: tall ? .init(dx: 0.2, dy: along) : .init(dx: along, dy: 0.5))
            XCTAssertTrue(title.contains(man.lowercased() == "you" ? "Test Kid" : man), "\(title) is not \(man)")
        }
        let place = app.buttons["line-up"].firstMatch, man = place.label.components(separatedBy: ", ")[1].replacing(" (you)", with: "")
        XCTAssertTrue(app.page(behind: place).hasPrefix(man + ", "), place.label)
        let all = try XCTUnwrap(Int(app.buttons["open-squad"].firstMatch.label.filter(\.isNumber))), everybody = squad(app, shot: name + "-everybody")
        XCTAssertEqual(everybody.count, all)
        XCTAssertEqual(everybody.filter { $0.contains("(you)") }.count, 1)
        for label in everybody { XCTAssertNotNil(label.range(of: "^.+, [A-Z][a-z -]+, age \\d+, overall \\d+$", options: .regularExpression), label) }

        show("Stats")
        for text in ["Top scorers", "Most assists", "The club"] { XCTAssertTrue(app.staticTexts[text].firstMatch.waitForExistence(timeout: 5), text) }
        try shoot(app, name + "-stats")
        let scorer = app.buttons["top-row"].firstMatch, club = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'link-'")).firstMatch
        XCTAssertTrue(app.page(behind: scorer).hasPrefix(scorer.label.components(separatedBy: ", ")[0].replacing(" (you)", with: "")), scorer.label)
        XCTAssertTrue(app.page(behind: club).hasPrefix(club.identifier.dropFirst(5) + ", "), club.label)

        show("Fixtures")
        XCTAssertTrue(app.staticTexts["Coming up"].firstMatch.waitForExistence(timeout: 5))
        check("coming-row", 5...5, ".+, (home|away)\\. .+")
        check("result-row", 1...7, "(Won|Drew|Lost) \\d+ to \\d+ against .+\\. (Home|Away), .+")
        try shoot(app, name + "-fixtures")
        let coming = app.buttons["coming-row"].firstMatch, result = app.buttons["result-row"].firstMatch
        XCTAssertTrue(app.page(behind: coming).hasPrefix(coming.label.components(separatedBy: ", ")[0] + ", "), coming.label)
        XCTAssertTrue(result.label.contains("against " + app.page(behind: result).components(separatedBy: ", ")[0]), result.label)
    }

    /// Opens the full squad, reads every row and goes back.
    @MainActor private func squad(_ app: XCUIApplication, shot: String? = nil) -> [String] {
        let open = app.buttons["open-squad"].firstMatch, row = app.descendants(matching: .any)["squad-row"].firstMatch
        for _ in 0..<60 where open.frame.midY > app.frame.maxY - 160 { drag(app, 300) }
        open.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the squad does not open")
        let found = app.descendants(matching: .any).matching(identifier: "squad-row").allElementsBoundByIndex.map(\.label)
        if let shot, let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: shot + ".png")) }
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 10))
        return found
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat, speed: CGFloat = 900) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: points > 0 ? 0.8 : 0.25))   // the edge, away from the buttons
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: .init(speed), thenHoldForDuration: 0.2)
    }

    @MainActor private func shoot(_ app: XCUIApplication, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        RunLoop.current.run(until: .now + 1)
        try app.audit(name)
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
