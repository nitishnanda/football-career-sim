import XCTest

/// The headlines on the Season tab and the inbox behind its button, at the usual and the largest text size.
/// With SHOTS set to a folder it also leaves pictures of each part there, a screen at a time, and what Apple's accessibility check says.
final class InboxUITests: XCTestCase {
    @MainActor func testTheInboxAndTheHeadlines() throws { try inbox("inbox", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheInboxAndTheHeadlinesAtTheLargestTextSize() throws { try inbox("inbox-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    @MainActor private func inbox(_ name: String, size: String) throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-UIPreferredContentSizeCategoryName", size]
        app.launch()
        let play = app.buttons["next"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 180))
        wait(for: [expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: play)], timeout: 180)

        func all(_ id: String) -> [XCUIElement] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex }
        let open = app.buttons["inbox"].firstMatch, title = app.descendants(matching: .any)["page-title"].firstMatch, back = app.navigationBars.buttons.element(boundBy: 0)
        func titled(_ pattern: String) {
            wait(for: [expectation(for: NSPredicate(format: "exists == true AND label MATCHES %@", pattern), evaluatedWith: title)], timeout: 20)
        }
        func spoken() -> String { open.label + ", " + (open.value as? String ?? "") }   // the count is in the badge, or in the label at the largest sizes

        // the headlines, with the older ones behind a button
        let more = app.buttons["more-Around the leagues"].firstMatch
        XCTAssertEqual(all("headline").count, 5)
        for headline in all("headline") { XCTAssertNotNil(headline.label.range(of: "^.+\\. 20\\d\\d/\\d\\d(, Week \\d+)?$", options: .regularExpression), headline.label) }
        try shoot(app, name + "-count", top: open, pages: 1)
        reach(app, all("headline")[0])
        try shoot(app, name + "-headlines", top: all("headline")[0], pages: 5, until: more)
        reach(app, more)
        more.tap()
        XCTAssertGreaterThan(all("headline").count, 5)
        reach(app, more)
        more.tap()

        // the list
        let matter = try XCTUnwrap(Int(spoken().filter(\.isNumber)), "the button says \(spoken())")
        reach(app, app.buttons["last-match"].firstMatch)   // the page is long, and the button is in the bar
        open.tap()
        titled("Inbox, \\d+ unread")
        let count = try XCTUnwrap(Int(title.label.filter(\.isNumber)))
        XCTAssertGreaterThan(count, matter, "the badge counts everything")
        XCTAssertEqual(all("message").count, 10)
        for message in all("message") { XCTAssertNotNil(message.label.range(of: "^(Unread\\. )?.+\\. (Club|National team|Medical staff|Your agent), 20\\d\\d/\\d\\d(, Week \\d+)?$", options: .regularExpression), message.label) }
        XCTAssertFalse(all("past-decision").isEmpty)
        try shoot(app, name + "-list", top: title, pages: 30)

        // opening a message reads it, and only that one
        let message = app.buttons["message"].firstMatch, before = message.label, subject = before.replacing("Unread. ", with: "").components(separatedBy: ". ")[0]
        XCTAssertTrue(before.hasPrefix("Unread. "))
        reach(app, message)
        message.tap()
        titled(NSRegularExpression.escapedPattern(for: subject) + ", .+")
        XCTAssertTrue(app.staticTexts["message-text"].firstMatch.exists)
        try shoot(app, name + "-message", top: title, pages: 30)
        back.tap()
        titled("Inbox, \(count - 1) unread")
        XCTAssertEqual(message.label, before.replacing("Unread. ", with: ""))

        // the filters
        for (part, from) in [("Medical", "Medical staff"), ("National", "National team")] {
            show(app, part)
            wait(for: [expectation(for: NSPredicate(format: "label CONTAINS %@", from), evaluatedWith: message)], timeout: 5)
            for row in all("message") { XCTAssertTrue(row.label.contains(". \(from), "), "\(row.label) is not \(part)") }
        }
        show(app, "All")

        // all at once, and the count is gone
        let everything = app.buttons["Mark all as read"].firstMatch
        reach(app, everything)
        everything.tap()
        titled("Inbox, Nothing unread")
        XCTAssertTrue(everything.waitForNonExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))
        XCTAssertEqual(spoken(), "Inbox, ")
        try shoot(app, name + "-read", top: open, pages: 1)
    }

    @MainActor private func show(_ app: XCUIApplication, _ part: String) {
        for _ in 0..<60 where !app.buttons[part].isHittable || app.buttons[part].frame.minY < 110 { drag(app, -500) }
        app.buttons[part].tap()
    }

    /// Scrolls until the element is between the bars.
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        for _ in 0..<80 {
            let middle = element.frame.midY
            if middle > 150, middle < app.frame.maxY - 170, element.isHittable { return }
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 480))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat, speed: CGFloat = 900) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.9, dy: points > 0 ? 0.75 : 0.25))   // away from the left edge, which goes back a page
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: .init(speed), thenHoldForDuration: 0.2)
    }

    /// Pictures a screen at a time, until the page ends or the last element given is in sight. top is something that scrolls along with it.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, top: XCUIElement, pages: Int, until end: XCUIElement? = nil) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        RunLoop.current.run(until: .now + 1)
        for page in 1...pages {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            if page == pages || end.map({ $0.frame.maxY < app.frame.maxY - 150 }) == true { break }
            let before = top.frame.minY
            drag(app, 480, speed: 300)
            RunLoop.current.run(until: .now + 1)
            if abs(top.frame.minY - before) < 120 { break }
        }
        try app.audit(name)   // last, because it can scroll back to the top
    }
}
