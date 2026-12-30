import XCTest

/// The Career tab. With SHOTS set to a folder it also leaves pictures there, and prints what Apple's accessibility check says.
final class CareerUITests: XCTestCase {
    private static let usual = "UICTContentSizeCategoryL", largest = "UICTContentSizeCategoryAccessibilityXXXL"

    @MainActor func testAYoungPlayer() throws { try career("career", size: Self.usual) }
    @MainActor func testAYoungPlayerAtTheLargestTextSize() throws { try career("career-largest", size: Self.largest) }
    @MainActor func testAVeteranWithTrophies() throws { try career("veteran", size: Self.usual, ["-until", "retire"]) }
    @MainActor func testAVeteranAtTheLargestTextSize() throws { try career("veteran-largest", size: Self.largest, ["-until", "retire"]) }

    @MainActor func testAGoalkeeper() throws { try career("goalkeeper", size: Self.usual, ["-keeper", "-until", "retire"]) }
    @MainActor func testAGoalkeeperAtTheLargestTextSize() throws { try career("goalkeeper-largest", size: Self.largest, ["-keeper", "-until", "retire"]) }

    @MainActor func testTheStats() throws { try stats("stats", size: Self.usual) }
    @MainActor func testTheStatsAtTheLargestTextSize() throws { try stats("stats-largest", size: Self.largest) }

    /// Both sheets, each behind its side of the switch.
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
            let side = app.buttons[sheet.capitalized].firstMatch, link = app.buttons["open-" + sheet].firstMatch
            reach(app, side)
            side.tap()
            XCTAssertTrue(link.waitForExistence(timeout: 5))
            XCTAssertEqual(all("country-status").count, sheet == "country" ? 1 : 0)
            reach(app, link)
            try picture(name + "-link-" + sheet)
            link.tap()
            XCTAssertTrue(all("stat-line").firstMatch.waitForExistence(timeout: 20))
            for title in sections { XCTAssertTrue(app.staticTexts[title].exists, title) }
            for line in all("stat-line").allElementsBoundByIndex.map(\.label) {
                XCTAssertNotNil(line.range(of: "^.+, [\\d,]+ apps?, \\d+ goals?, \\d+ assists?, [\\d,]+ minutes?, rating \\d\\.\\d\\d, won \\d+, drawn \\d+, lost \\d+$", options: .regularExpression), line)
            }
            try shootSheet(app, name + "-" + sheet)
            if sheet == "club" {
                XCTAssertEqual(all("record").count, 5)
                let more = app.buttons["more-opponent"].firstMatch, before = all("stat-line").count
                reach(app, more)
                more.tap()
                XCTAssertGreaterThan(all("stat-line").count, before)
            }
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Close"].firstMatch.waitForNonExistence(timeout: 10))
        }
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

        // a drag along the line and a tap on it both pick a season, for the number and for the card
        let points = all("season-point").allElementsBoundByIndex, overall = all("overall").firstMatch, card = app.buttons["season-card"].firstMatch
        func shows(_ point: XCUIElement) {
            let season = String(point.label.prefix(7))
            wait(for: [expectation(for: NSPredicate(format: "label CONTAINS %@", "in " + season), evaluatedWith: overall)], timeout: 5)
            XCTAssertTrue(card.label.hasPrefix(season + ", age "), card.label)
            XCTAssertTrue(point.isSelected)
        }
        let newest = try XCTUnwrap(points.last), oldest = try XCTUnwrap(points.first)
        if options.contains("retire") { XCTAssertGreaterThan(points.count, 17) }
        reach(app, newest)
        shows(newest)
        newest.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).press(forDuration: 0.05, thenDragTo: oldest.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)), withVelocity: 300, thenHoldForDuration: 0.2)
        shows(oldest)
        try picture(name + "-oldest")
        reach(app, newest)   // the first season says less above the line, which moves it up, under the bar when the text is large
        newest.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.5)).tap()
        shows(newest)

        // the pages behind it
        try open(app, card, name + "-season", at: size == Self.usual ? 0.5 : 0.05)
        try open(app, app.buttons["peaks"].firstMatch, name + "-peaks")
        try open(app, app.buttons["link-Contract and transfers"].firstMatch, name + "-contract")
        if options.contains("-keeper") { return }   // his groups have no parts, and his trophies are like anybody's

        // one group at a time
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
            let trophies = app.buttons.matching(identifier: "trophy").allElementsBoundByIndex   // the League tab's symbol is also called "trophy"
            XCTAssertGreaterThan(trophies.count, 1)
            XCTAssertEqual(Set(trophies.map(\.label)).count, trophies.count, "the same trophy twice: \(trophies.map(\.label))")
            for trophy in [trophies[0], trophies[1]] {
                reach(app, trophy)
                trophy.tap()
                wait(for: [expectation(for: NSPredicate(format: "value == 'expanded'"), evaluatedWith: trophy)], timeout: 5)
                XCTAssertNotNil(all("trophy-seasons").firstMatch.label.range(of: "^.+, 20\\d\\d/\\d\\d(, 20\\d\\d/\\d\\d)*$", options: .regularExpression), all("trophy-seasons").firstMatch.label)
            }
            XCTAssertEqual(trophies[0].value as? String, "collapsed", "two trophies are open")
            try picture(name + "-trophies")
            reach(app, trophies[1])   // opening it can leave it above the top when the text is large
            trophies[1].tap()
            XCTAssertTrue(all("trophy-seasons").firstMatch.waitForNonExistence(timeout: 5))
        }

        if folder != nil { try app.audit(name) }
    }

    /// Opens a page, leaves pictures of all of it, and comes back.
    @MainActor private func open(_ app: XCUIApplication, _ link: XCUIElement, _ name: String, at: CGFloat = 0.5) throws {
        reach(app, link, at: at)
        link.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: at)).tap()
        let title = app.descendants(matching: .any)["page-title"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 20), "\(link) opens nothing")
        if name.hasSuffix("-season") { XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "stat-line").firstMatch.exists) }
        if name.hasSuffix("-peaks") { XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "peak").count, 4) }
        if folder != nil {
            for page in 1...20 {
                try picture(name + String(format: "-%02d", page))
                let before = title.frame.minY
                drag(app, 480)
                if abs(title.frame.minY - before) < 60 { break }
            }
        }
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))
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
        let end = app.buttons["link-Contract and transfers"].firstMatch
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
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // away from the edges, which go back a page or grab the scroll bar
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
    }
}
