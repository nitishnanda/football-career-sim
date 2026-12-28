import XCTest

/// The League tab. With SHOTS set to a folder, it also leaves pictures of every part there, what VoiceOver reads, and what Apple's accessibility check says.
final class LeagueUITests: XCTestCase {
    @MainActor func testTheLeagueScreen() throws { try leagueScreen("league", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheLeagueScreenAtTheLargestTextSize() throws { try leagueScreen("league-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor func testTheU18League() throws { try youthLeague("u18-league", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheU18LeagueAtTheLargestTextSize() throws { try youthLeague("u18-league-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor func testTheGroups() throws { try groups("groups", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheGroupsAtTheLargestTextSize() throws { try groups("groups-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    /// Up to 2023/24 the European competitions are played in groups, each with a small table of its own.
    @MainActor private func groups(_ name: String, size: String) throws {
        let app = launch(["-year", "2013"], size: size)
        try pick(app, ["Champions League"], name)
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasPrefix("Number 1, ") }.count, 8)
        XCTAssertEqual(labels(app, "league-row").filter { $0.contains("Round of 16 place") }.count, 16)
        XCTAssertEqual(labels(app, "league-row").filter { $0.contains("Europa League place") }.count, 8)
        XCTAssertTrue(app.staticTexts["Group A"].exists)
        try shoot(app, name + "-table")
        try pick(app, ["Europa League"], name)
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasPrefix("Number 1, ") }.count, 12)
        show(app, "Matches")
        XCTAssertTrue((any(app, "round").value as? String ?? "").hasPrefix("Group stage, game "))
        try shoot(app, name + "-matches")
    }

    @MainActor private func show(_ app: XCUIApplication, _ part: String) { toTop(app); app.buttons[part].firstMatch.tap() }

    /// The tab opens on the U18 league while he plays in it. It has no cups; the other competitions are in the menu.
    @MainActor private func youthLeague(_ name: String, size: String) throws {
        let app = launch(["-until", "u18"], size: size), title = any(app, "competition").value as? String ?? ""
        func show(_ part: String) { toTop(app); app.buttons[part].firstMatch.tap() }
        XCTAssertTrue(title.hasPrefix("U18 "), title)
        XCTAssertFalse(app.buttons["Cups"].exists)
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasSuffix("Your club") }.count, 1)
        try shoot(app, name + "-table")
        show("Matches")
        XCTAssertTrue((any(app, "round").value as? String ?? "").hasPrefix("Match "))
        try shoot(app, name + "-matches")
        show("Leaders")
        XCTAssertTrue(app.staticTexts["Assists"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Ballon d'Or race"].exists)
        XCTAssertTrue((6...10).contains(labels(app, "leader-row").count), "\(labels(app, "leader-row").count) leaders")
        try shoot(app, name + "-leaders")
        try pick(app, [String(title.dropFirst(4))], name)
        XCTAssertTrue(app.buttons["Cups"].waitForExistence(timeout: 10))
    }

    @MainActor private func launch(_ more: [String] = [], size: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "league", "-UIPreferredContentSizeCategoryName", size] + more
        app.launch()
        let next = app.buttons["next"].firstMatch, end = Date.now.addingTimeInterval(180)
        while !(next.exists && next.isEnabled && any(app, "competition").exists) {
            guard Date.now < end else { XCTFail("the League screen of the demo career never came up"); break }
            RunLoop.current.run(until: .now + 0.2)
        }
        return app
    }

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    @MainActor private func labels(_ app: XCUIApplication, _ id: String) -> [String] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex.map(\.label) }

    @MainActor private func leagueScreen(_ name: String, size: String) throws {
        let app = launch(size: size)
        func check(_ id: String, _ count: ClosedRange<Int>, _ pattern: String) {
            let found = labels(app, id)
            XCTAssertTrue(count.contains(found.count), "\(found.count) of \(id)")
            for label in found { XCTAssertNotNil(label.range(of: pattern, options: .regularExpression), label) }
        }
        func show(_ part: String) { toTop(app); app.buttons[part].firstMatch.tap() }

        XCTAssertEqual(any(app, "competition").value as? String, "Premier League")
        check("league-row", 20...20, "^(Number \\d+|Unranked), .+, \\d+ points?, won \\d+, drawn \\d+, lost \\d+, goal difference [+-]?\\d+, last results( (won|drawn|lost)){5}(\\. (Champions League|Europa League|Conference League|Relegation) place)?(\\. Your club)?$")
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasSuffix("Your club") }.count, 1)
        check("standing", 1...1, "^Your club is \\d+(st|nd|rd|th) of 20, with \\d+ points?\\. (\\d+ points? (behind the top|clear at the top)|Level on points (with|at) the top)(\\. .+)?$")
        check("around", 1...1, "^From the top to the clubs below you: (.+ \\d+(, your club)?(, |$)){4,}$")
        XCTAssertTrue(app.staticTexts["Top scorers"].exists)
        check("leader-row", 5...5, "^Number \\d, .+, \\d+(\\. You)?$")
        XCTAssertEqual(labels(app, "my-goals").count, labels(app, "leader-row").contains { $0.hasSuffix(". You") } ? 0 : 1)
        try shoot(app, name + "-table")
        toTop(app)
        let place = app.buttons["league-row"].firstMatch
        XCTAssertTrue(app.page(behind: place).hasPrefix(place.label.components(separatedBy: ", ")[1] + ", "), place.label)

        show("Matches")
        let round = any(app, "round"), match = "^(.+ \\d+, .+ \\d+|.+ against .+, not played yet)$"
        XCTAssertTrue(round.waitForExistence(timeout: 5))
        XCTAssertEqual(round.value as? String, "Matchday 9")
        check("match-row", 20...20, match)   // the next round and the last one
        XCTAssertTrue(app.staticTexts["Matchday 8"].exists)
        try shoot(app, name + "-matches")
        let tie = any(app, "match-row"), clubs = tie.label.replacing(", not played yet", with: "").components(separatedBy: " against ")
        for (club, at) in zip(clubs, name.hasSuffix("largest") ? [CGVector(dx: 0.3, dy: 0.2), .init(dx: 0.3, dy: 0.5)] : [.init(dx: 0.2, dy: 0.5), .init(dx: 0.8, dy: 0.5)]) {
            XCTAssertTrue(app.page(behind: tie, at: at).hasPrefix(club + ", "), "\(club) of \(tie.label)")
        }
        toTop(app)
        app.buttons["Previous round"].firstMatch.tap()
        expect(round, "Matchday 8")
        check("match-row", 10...10, "^.+ \\d+, .+ \\d+$")
        app.buttons["Previous round"].firstMatch.tap()
        expect(round, "Matchday 7")

        show("Leaders")
        XCTAssertTrue(app.staticTexts["Ballon d'Or race"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Young Player race"].exists)
        check("leader-row", 23...25, "^(Number \\d+|Unranked), .+, .+, (\\d+|\\d\\.\\d\\d|\\d+ goals?, \\d+ assists?, (\\d+%|outside the shortlist))(\\. You)?$")   // he has a line of his own in a race when he is not in the first five
        try shoot(app, name + "-leaders")
        let leader = app.buttons["leader-row"].firstMatch
        XCTAssertTrue(app.page(behind: leader).hasPrefix(leader.label.components(separatedBy: ", ")[1] + ", "), leader.label)

        show("Cups")
        XCTAssertTrue(app.staticTexts["FA Cup"].waitForExistence(timeout: 5))
        check("cup-row", 8...30, "^.+, .+$")
        for cup in ["Carabao Cup", "Jersey Mike's Trophy", "Community Shield", "UEFA Super Cup"] { XCTAssertTrue(app.staticTexts[cup].exists, cup) }
        try shoot(app, name + "-cups")
        let cup = app.buttons["cup-row"].firstMatch
        XCTAssertTrue(cup.label.contains(app.page(behind: cup).components(separatedBy: ", ")[0]), cup.label)
        let draw = any(app, "draw"), ties = labels(app, "match-row").count
        XCTAssertEqual(ties, 0)
        reach(app, draw)
        draw.tap()
        XCTAssertTrue(any(app, "match-row").waitForExistence(timeout: 5))

        try pick(app, ["Championship"], name)
        show("Table")
        check("league-row", 24...24, "goal difference [+-]?\\d+, last results( (won|drawn|lost)){5}(\\. (Promotion|Play-off|Relegation) place)?$")
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasSuffix("Promotion place") }.count, 2)
        XCTAssertEqual(labels(app, "league-row").filter { $0.hasSuffix("Play-off place") }.count, 6)
        XCTAssertEqual(labels(app, "standing").count, 0, "his club is not in this league")
        try pick(app, ["Champions League"], name)
        check("league-row", 36...36, "goal difference [+-]?\\d+(\\. (Round of 16|Play-off) place)?(\\. Your club)?$")
        try shoot(app, name + "-europe")
        show("Matches")
        expect(round, "League phase, game 2")
        check("match-row", 36...36, "^(.+ \\d+, .+ \\d+|.+ against .+, (played|not played yet))$")
        try shoot(app, name + "-europe-matches")
        try pick(app, ["Spain", "Primera Federación G1"], name)   // the longest name there is
        expect(round, "Matchday 9")   // the round chosen before does not carry over
    }

    @MainActor private func expect(_ element: XCUIElement, _ value: String) {
        wait(for: [expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)], timeout: 10)
    }

    /// Chooses a competition from the title, behind the name of its country where it has one.
    @MainActor private func pick(_ app: XCUIApplication, _ path: [String], _ name: String) throws {
        toTop(app)
        let title = any(app, "competition")
        RunLoop.current.run(until: .now + 1)   // the page bounces at the top, and a press then only stops it
        title.tap()
        for (step, item) in path.enumerated() {
            let button = app.buttons[item].firstMatch
            RunLoop.current.run(until: .now + 1)
            try picture(name + "-menu-\(path.last!)-\(step)".replacing(" ", with: "-"))
            for _ in 0..<20 where !(button.exists && button.isHittable) {   // a long menu scrolls, and only lists what is near
                let from = app.coordinate(withNormalizedOffset: .init(dx: 0.4, dy: 0.6))
                from.press(forDuration: 0.02, thenDragTo: from.withOffset(.init(dx: 0, dy: -260)), withVelocity: 900, thenHoldForDuration: 0.1)
            }
            XCTAssertTrue(button.exists, "the menu has no \(item)")
            button.tap()
        }
        expect(title, path.last!)
        if !name.hasSuffix("largest") {   // there the title is in the page, which scrolls behind the button
            XCTAssertFalse(title.frame.intersects(app.buttons["Your player and settings"].firstMatch.frame), "\(path.last!) runs into the player's button")
        }
        RunLoop.current.run(until: .now + 1)
        try picture(name + "-title-\(path.last!)".replacing(" ", with: "-"))
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.02, dy: points > 0 ? 0.75 : 0.3))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
    }

    @MainActor private func toTop(_ app: XCUIApplication) {
        let parts = app.segmentedControls.firstMatch
        for _ in 0..<60 where parts.frame.minY < 120 { drag(app, -480) }
    }

    /// Scrolls until the element is between the bars and can be pressed.
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<60 {
            let middle = element.frame.midY
            if (130...app.frame.maxY - 160).contains(middle) { return }
            drag(app, middle < app.frame.midY ? -200 : 200)
        }
        XCTFail("cannot reach \(element)")
    }

    private var folder: URL? { ProcessInfo.processInfo.environment["SHOTS"].flatMap { $0.isEmpty ? nil : URL(filePath: $0) } }

    @MainActor private func picture(_ name: String) throws {
        if let folder { try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + ".png")) }
    }

    /// The whole part, a screen at a time.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String) throws {
        guard let folder else { return }
        try app.scrollViews.firstMatch.debugDescription.write(to: folder.appending(path: name + ".txt"), atomically: true, encoding: .utf8)
        RunLoop.current.run(until: .now + 3)   // the club logos arrive
        let parts = app.segmentedControls.firstMatch
        var top = -CGFloat.infinity
        while parts.frame.minY > top + 2 { top = parts.frame.minY; drag(app, -480) }   // to the very top: text half behind the bar fails the contrast check
        try app.audit(name)
        for page in 1...40 {
            if page < 5 { try picture(name + String(format: "-%02d", page)) }   // a long table goes on in the same way
            let before = parts.frame.minY
            drag(app, 480)
            RunLoop.current.run(until: .now + (page < 5 ? 1 : 0.3))
            if abs(parts.frame.minY - before) < 2 { break }
        }
        try picture(name + "-end")
    }
}
