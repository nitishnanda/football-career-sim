import XCTest

/// The Career tab. With SHOTS set to a folder it also leaves pictures there, and prints what Apple's accessibility check says.
final class CareerUITests: XCTestCase {
    private static let usual = "UICTContentSizeCategoryL", largest = "UICTContentSizeCategoryAccessibilityXXXL"

    @MainActor func testAYoungPlayer() throws { try career("career", size: Self.usual) }
    @MainActor func testAYoungPlayerAtTheLargestTextSize() throws { try career("career-largest", size: Self.largest) }
    @MainActor func testAVeteranWithTrophies() throws { try career("veteran", size: Self.usual, ["-until", "retire"]) }
    @MainActor func testAVeteranAtTheLargestTextSize() throws { try career("veteran-largest", size: Self.largest, ["-until", "retire"]) }

    @MainActor private func career(_ name: String, size: String, _ options: [String] = []) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "career", "-UIPreferredContentSizeCategoryName", size] + options
        app.launch()
        if !options.isEmpty {
            let later = app.buttons["Decide later"].firstMatch
            repeat {   // the save of the last demo can show its own sheet for a moment, before the new demo starts
                XCTAssertTrue(later.waitForExistence(timeout: 180))
                RunLoop.current.run(until: .now + 6)
            } while !later.exists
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

        XCTAssertEqual(all("peak").count, 4)
        if folder != nil { drag(app, 200); try picture(name + "-peak") }   // the pages above can cut the chart in two
        let more = app.buttons["Show childhood seasons"].firstMatch, before = all("season-row").count
        XCTAssertGreaterThan(before, 2)
        reach(app, more)
        more.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        XCTAssertEqual(all("season-row").count, before + 8, "the years from 7 to 14")
        for row in ["peak", "season-row"] { XCTAssertGreaterThan(all(row).firstMatch.frame.height, 37, "\(row) is too small to find with a finger") }
        if folder != nil { try app.performAccessibilityAudit { issue in print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")"); return true } }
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
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<60 {
            let middle = element.frame.midY, bar = app.buttons.matching(NSPredicate(format: "identifier IN {'next', 'choose'}")).firstMatch.frame.minY
            if middle > 150, middle < bar - 20, element.isHittable { return }
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 400))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: points > 0 ? 0.75 : 0.25))   // the edge, away from the buttons
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
    }
}
