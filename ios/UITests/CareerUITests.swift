import XCTest

/// The Career tab. With SHOTS set to a folder it also leaves pictures there, and prints what Apple's accessibility check says.
final class CareerUITests: XCTestCase {
    private static let usual = "UICTContentSizeCategoryL", largest = "UICTContentSizeCategoryAccessibilityXXXL"

    @MainActor func testAYoungPlayer() throws { try career("career", size: Self.usual) }
    @MainActor func testAYoungPlayerAtTheLargestTextSize() throws { try career("career-largest", size: Self.largest) }
    @MainActor func testAVeteranWithTrophies() throws { try career("veteran", size: Self.usual, ["-until", "retire"]) }
    @MainActor func testAVeteranAtTheLargestTextSize() throws { try career("veteran-largest", size: Self.largest, ["-until", "retire"]) }

    @MainActor func testTheStats() throws { try stats("stats", size: Self.usual) }
    @MainActor func testTheStatsAtTheLargestTextSize() throws { try stats("stats-largest", size: Self.largest) }

    /// Both sheets, and a season that opens in place.
    @MainActor private func stats(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "career", "-until", "retire", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let later = app.buttons["Decide later"].firstMatch
        XCTAssertTrue(later.waitForExistence(timeout: 180))
        later.tap()
        XCTAssertTrue(later.waitForNonExistence(timeout: 10))
        func all(_ id: String) -> XCUIElementQuery { app.descendants(matching: .any).matching(identifier: id) }
        for (sheet, sections) in [("club", ["By club", "By competition", "By manager", "By opponent", "Home and away", "Records"]), ("country", ["By competition", "By year"])] {
            let card = app.buttons["open-" + sheet].firstMatch
            reach(app, card, at: size == Self.usual ? 0.5 : 0.1)
            if folder != nil { try picture(name + "-card-" + sheet) }
            card.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: size == Self.usual ? 0.5 : 0.1)).tap()
            XCTAssertTrue(all("stat-line").firstMatch.waitForExistence(timeout: 20))
            for title in sections { XCTAssertTrue(app.staticTexts[title].exists, title) }
            for line in all("stat-line").allElementsBoundByIndex.map(\.label) {
                XCTAssertNotNil(line.range(of: "^.+, [\\d,]+ apps?, \\d+ goals?, \\d+ assists?, [\\d,]+ minutes?, rating \\d\\.\\d\\d, won \\d+, drawn \\d+, lost \\d+$", options: .regularExpression), line)
            }
            try shootSheet(app, name + "-" + sheet)
            if sheet == "club" {
                XCTAssertEqual(all("record").count, 6)
                let more = app.buttons["more-opponent"].firstMatch, before = all("stat-line").count
                reach(app, more)
                more.tap()
                XCTAssertGreaterThan(all("stat-line").count, before)
            }
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Close"].firstMatch.waitForNonExistence(timeout: 10))
        }
        let season = app.buttons.matching(identifier: "season-row").firstMatch
        reach(app, season)
        season.tap()
        XCTAssertTrue(all("stat-line").firstMatch.waitForExistence(timeout: 5))
        wait(for: [expectation(for: NSPredicate(format: "value == 'expanded'"), evaluatedWith: season)], timeout: 5)
        if folder != nil { for _ in 0..<6 where season.frame.minY > 250 { drag(app, (season.frame.minY - 180) / 2) } }
        try picture(name + "-season")
        reach(app, season)
        season.tap()
        XCTAssertTrue(all("stat-line").firstMatch.waitForNonExistence(timeout: 5))
    }

    /// The sheet a page at a time, and back to the top.
    @MainActor private func shootSheet(_ app: XCUIApplication, _ name: String) throws {
        guard folder != nil else { return }
        try app.audit(name)
        let title = app.descendants(matching: .any)["sheet-title"].firstMatch
        for page in 1...40 {
            try picture(name + String(format: "-%02d", page))
            let before = title.frame.minY
            drag(app, 480)
            if abs(title.frame.minY - before) < 120 { break }
        }
        for _ in 0..<60 where title.frame.minY < 60 { drag(app, -480) }
    }

    @MainActor private func career(_ name: String, size: String, _ options: [String] = []) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "career", "-UIPreferredContentSizeCategoryName", size] + options
        app.launch()
        if !options.isEmpty {
            let later = app.buttons["Decide later"].firstMatch
            XCTAssertTrue(later.waitForExistence(timeout: 180))
            later.tap()
            XCTAssertTrue(later.waitForNonExistence(timeout: 10))
        } else {
            XCTAssertTrue(app.buttons["next"].firstMatch.waitForExistence(timeout: 180))
            wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: app.buttons["next"].firstMatch)], timeout: 180)
        }
        func all(_ id: String) -> XCUIElementQuery { app.descendants(matching: .any).matching(identifier: id) }
        XCTAssertTrue(all("player").firstMatch.waitForExistence(timeout: 30))
        try shoot(app, name)

        // one group at a time, like the mockup
        let pace = app.buttons["attribute-pac"].firstMatch, shooting = app.buttons["attribute-sho"].firstMatch
        reach(app, pace)
        XCTAssertTrue((pace.value as? String)?.hasSuffix("collapsed") == true)
        pace.tap()
        wait(for: [expectation(for: NSPredicate(format: "value ENDSWITH 'expanded'"), evaluatedWith: pace)], timeout: 5)
        XCTAssertEqual(all("part").count, 2)
        reach(app, shooting)
        shooting.tap()
        wait(for: [expectation(for: NSPredicate(format: "value ENDSWITH 'expanded'"), evaluatedWith: shooting)], timeout: 5)
        XCTAssertTrue((pace.value as? String)?.hasSuffix("collapsed") == true, "two groups are open")
        XCTAssertEqual(all("part").count, 6)
        try picture(name + "-open")
        shooting.tap()
        XCTAssertTrue(all("part").firstMatch.waitForNonExistence(timeout: 5))

        if options.contains("retire") {   // one trophy at a time
            let trophies = all("trophy").allElementsBoundByIndex
            XCTAssertGreaterThan(trophies.count, 1)
            XCTAssertEqual(Set(trophies.map(\.label)).count, trophies.count, "the same trophy twice")
            for trophy in [trophies[0], trophies[1]] {
                reach(app, trophy)
                trophy.tap()
                wait(for: [expectation(for: NSPredicate(format: "value == 'expanded'"), evaluatedWith: trophy)], timeout: 5)
                XCTAssertNotNil(all("trophy-seasons").firstMatch.label.range(of: "^.+, 20\\d\\d/\\d\\d(, 20\\d\\d/\\d\\d)*$", options: .regularExpression), all("trophy-seasons").firstMatch.label)
            }
            XCTAssertEqual(trophies[0].value as? String, "collapsed", "two trophies are open")
            try picture(name + "-trophies")
            trophies[1].tap()
            XCTAssertTrue(all("trophy-seasons").firstMatch.waitForNonExistence(timeout: 5))
        }

        XCTAssertEqual(all("peak").count, 4)
        if folder != nil { drag(app, 200); try picture(name + "-peak") }   // the pages above can cut the chart in two
        let more = app.buttons["Show childhood seasons"].firstMatch, before = all("season-row").count
        XCTAssertGreaterThan(before, 2)
        reach(app, more)
        more.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        XCTAssertEqual(all("season-row").count, before + 8, "the years from 7 to 14")
        for row in ["peak", "season-row"] { XCTAssertGreaterThan(all(row).firstMatch.frame.height, 37, "\(row) is too small to find with a finger") }
        if folder != nil { try app.audit(name) }
    }

    private var folder: URL? { ProcessInfo.processInfo.environment["SHOTS"].flatMap { $0.isEmpty ? nil : URL(filePath: $0) } }

    @MainActor private func picture(_ name: String) throws {
        guard let folder else { return }
        RunLoop.current.run(until: .now + 1)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + ".png"))
    }

    /// The whole screen, a page at a time, and back to the top.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String) throws {
        guard folder != nil else { return }
        let end = app.buttons["Show childhood seasons"].firstMatch
        for page in 1...30 {
            try picture(name + String(format: "-%02d", page))
            if end.frame.maxY < app.frame.maxY - 100 { break }
            drag(app, 400)
        }
        for _ in 0..<40 where app.descendants(matching: .any)["player"].firstMatch.frame.minY < 60 { drag(app, -480) }
    }

    /// Scrolls until the element is between the bars.
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement, at: CGFloat = 0.5) {
        for _ in 0..<60 {
            let middle = element.frame.minY + element.frame.height * at, bar = app.buttons.matching(NSPredicate(format: "identifier IN {'next', 'choose'}")).firstMatch.frame.minY
            if middle > 150, middle < bar - 20, at != 0.5 || element.isHittable { return }   // a card taller than the screen is not hittable in its middle
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 400))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: points > 0 ? 0.75 : 0.25))   // the edge, away from the buttons
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
    }
}
