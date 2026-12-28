import XCTest

/// The shot map on the Season tab, the touch map in a match report and the Ballon d'Or race, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each there, and what Apple's accessibility check says.
final class MapUITests: XCTestCase {
    @MainActor func testTheMaps() throws { try maps("maps", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheMapsAtTheLargestTextSize() throws { try maps("maps-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor private func maps(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)
        func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

        // the season's shots, all of them and then a part of them
        let shots = any("shot-map"), box = app.buttons["Box"].firstMatch
        func shown() throws -> Int { try XCTUnwrap(Int((shots.value as? String ?? "").prefix { $0.isNumber })) }
        XCTAssertTrue(shots.waitForExistence(timeout: 10))
        let every = try shown()
        XCTAssertGreaterThan(every, 0)
        try shoot(app, name + "-shots", from: box, pages: size.hasSuffix("XXXL") ? 2 : 1)
        reach(app, box)
        box.tap()
        XCTAssertLessThan(try shown(), every)
        try shoot(app, name + "-shots-box", from: box)

        // the touches of a match he scored in, which can be further back than the few matches shown at first, or still to come: his career changes with the game
        let more = app.buttons["more-Recent matches"].firstMatch
        reach(app, more)
        more.tap()
        let match = app.buttons.matching(NSPredicate(format: "identifier == 'recent-match' AND label CONTAINS 'Your rating' AND label CONTAINS 'goal'")).firstMatch
        for _ in 0..<20 where !match.exists {
            play.tap()
            RunLoop.current.run(until: .now + 1)
            wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 30)
        }
        reach(app, match)
        match.tap()
        let touches = any("touch-map")
        XCTAssertTrue(touches.waitForExistence(timeout: 20))
        XCTAssertTrue((touches.value as? String ?? "").contains("Goal "), "\(touches.value ?? "")")
        try shoot(app, name + "-touches", from: touches, pages: size.hasSuffix("XXXL") ? 2 : 1)

        // the race, with him in it wherever he is
        app.terminate()
        app.launchArguments += ["-tab", "league"]
        app.launch()
        let leaders = app.buttons["Leaders"].firstMatch
        XCTAssertTrue(leaders.waitForExistence(timeout: 180))
        leaders.tap()
        let race = app.staticTexts["Ballon d'Or race"].firstMatch
        XCTAssertTrue(race.waitForExistence(timeout: 10))
        try shoot(app, name + "-race", from: race, pages: size.hasSuffix("XXXL") ? 6 : 2)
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

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // away from the left edge, which goes back a page
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 300, thenHoldForDuration: 0.4)
    }

    /// From the element down, a screen at a time.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, from element: XCUIElement, pages: Int = 1) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        for _ in 0..<40 where element.frame.minY > 240 || element.frame.minY < 110 { drag(app, max(-400, min(400, element.frame.minY - 170))) }
        RunLoop.current.run(until: .now + 2)   // the club logos arrive
        for page in 1...pages {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + "-\(page).png"))
            if page < pages { drag(app, 480) }
        }
        try app.audit(name)   // last, because it moves the page
    }
}
