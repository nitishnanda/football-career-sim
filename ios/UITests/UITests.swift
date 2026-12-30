import XCTest

final class UITests: XCTestCase {
    @MainActor private func demo(_ more: String...) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo"] + more
        app.launch()
        waitForAButton(app, seconds: 180)
        XCTAssertTrue(canPlay(app), "the demo career never became playable")
        return app
    }

    @MainActor private func canPlay(_ app: XCUIApplication) -> Bool { app.buttons["next"].firstMatch.exists && app.buttons["next"].firstMatch.isEnabled }

    /// Waits until the game is ready for the next press: play, or a decision.
    @MainActor private func waitForAButton(_ app: XCUIApplication, seconds: TimeInterval) {
        let end = Date.now.addingTimeInterval(seconds)
        while !canPlay(app), !app.buttons["Continue"].exists {
            guard Date.now < end else { return XCTFail("nothing to press") }
            RunLoop.current.run(until: .now + 0.2)
        }
    }

    @MainActor func testTheDemoCareerPlaysTenMatches() {
        let app = demo()
        func next() -> String { app.buttons["next"].firstMatch.label }   // the block on the Season tab says which match it plays
        var played = 0, presses = 0
        while played < 10 {
            presses += 1
            XCTAssertLessThan(presses, 20, "stuck after \(played) matches")
            // the international break covers the screen for a moment, and a tap on it only closes it
            XCTAssertTrue(app.descendants(matching: .any)["competition-moment"].firstMatch.waitForNonExistence(timeout: 10))
            if canPlay(app) {
                let match = next()
                XCTAssertTrue(match.hasPrefix("Play next match: "), match)
                app.buttons["next"].firstMatch.tap()
                wait(for: [expectation(for: NSPredicate { _, _ in !app.buttons["next"].firstMatch.exists || next() != match }, evaluatedWith: nil)], timeout: 30)
                played += 1
            } else {
                app.buttons["Continue"].tap()
                XCTAssertTrue(app.buttons["Continue"].waitForNonExistence(timeout: 30))
            }
            waitForAButton(app, seconds: 30)
        }
    }

    @MainActor func testSimThreeShowsWhatWasPlayed() {
        let app = demo()
        XCTAssertTrue(app.buttons["next"].firstMatch.waitForExistence(timeout: 60))
        let three = app.buttons["Sim 3"].firstMatch
        reach(app, three)
        three.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Played '")).firstMatch.waitForExistence(timeout: 60))
    }

    @MainActor func testTheSeasonScreen() throws { try seasonScreen("season", size: "UICTContentSizeCategoryL") }
    @MainActor func testTheSeasonScreenAtTheLargestTextSize() throws { try seasonScreen("season-largest", size: "UICTContentSizeCategoryAccessibilityXXXL") }

    /// Every match and place has its own full text for VoiceOver. With SHOTS set to a folder, it also leaves pictures there, what VoiceOver reads, and what Apple's accessibility check says.
    @MainActor private func seasonScreen(_ name: String, size: String) throws {
        let app = demo("-UIPreferredContentSizeCategoryName", size)
        continueAfterFailure = true   // the pictures help to see what is wrong
        let shots = ProcessInfo.processInfo.environment["SHOTS"].flatMap { $0.isEmpty ? nil : URL(filePath: $0) }
        func shoot(_ part: String) throws { if let shots { try XCUIScreen.main.screenshot().pngRepresentation.write(to: shots.appending(path: "\(name)-\(part).png")) } }
        func rows(_ id: String) -> [XCUIElement] { app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex }

        let expected = [("last-match", 1, "^Last match, .+, .+\\. .+ \\d+, .+ \\d+"), ("recent-match", 4, "^(Won|Drew|Lost) \\d+ to \\d+ against .+\\. .+\\. (Your rating [\\d.]+|No rating)$"),
                        ("table-row", 3, "^Number \\d+, .+, \\d+ points, played \\d+, goal difference [+-]?\\d+(\\. Your club)?$")]
        for (id, count, pattern) in expected {
            let found = rows(id)
            XCTAssertEqual(found.count, count, id)
            for row in found {
                XCTAssertNotNil(row.label.range(of: pattern, options: .regularExpression), row.label)
            }
        }
        XCTAssertTrue(app.descendants(matching: .any)["focus"].firstMatch.exists)

        if let shots { try app.scrollViews.firstMatch.debugDescription.write(to: shots.appending(path: "\(name).txt"), atomically: true, encoding: .utf8) }
        RunLoop.current.run(until: .now + 5)   // the club logos arrive
        try shoot("top")
        if shots != nil { try app.audit(name + "-top") }
        func scroll(_ points: CGFloat) {
            let from = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.75))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 300, thenHoldForDuration: 0.4)
            RunLoop.current.run(until: .now + 1.5)
        }
        scroll(246)   // the mockup is scrolled 236 points; a drag takes about 10 to start
        try shoot("scrolled")
        let focus = app.descendants(matching: .any)["focus"].firstMatch
        reach(app, focus)
        XCTAssertEqual(focus.value as? String, "Finishing")
        focus.tap()
        app.buttons["Passing"].firstMatch.tap()
        app.buttons["Vision"].firstMatch.tap()
        wait(for: [expectation(for: NSPredicate(format: "value == 'Vision'"), evaluatedWith: focus)], timeout: 10)
        guard shots != nil else { return }
        // the rest of the screen, to see that nothing is cut off
        let last = app.staticTexts["Around the leagues"].firstMatch
        for page in 1...30 {
            let done = last.frame.maxY < app.frame.maxY - 90
            if done { break }
            scroll(480)
            try shoot("page\(page)")
        }
        XCTAssertLessThan(last.frame.maxY, app.frame.maxY - 60, "the end of the screen cannot be reached")
        try app.audit(name)
    }

    @MainActor func testEveryTabShowsTheCareer() {
        let app = demo()
        for (tab, text) in [("Team", "Likely line-up"), ("League", "Table"), ("Career", "When you peak"), ("Season", "Recent matches")] {
            app.tabBars.buttons[tab].firstMatch.tap()
            XCTAssertTrue(any(app, text).waitForExistence(timeout: 30), tab + " is empty")
        }
        app.tabBars.buttons["Search"].firstMatch.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30), "there is no search field")
        field.tap()
        field.typeText("Arsenal")
        XCTAssertTrue(app.staticTexts["Clubs"].firstMatch.waitForExistence(timeout: 30), "searching finds nothing")
    }

    // MARK: - Creating a player and decisions

    private static let usual = "UICTContentSizeCategoryL", largest = "UICTContentSizeCategoryAccessibilityXXXL"

    /// The demo with other options, once the sheet or button named is there.
    @MainActor private func launch(_ options: [String], size: String = usual, waitFor button: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-UIPreferredContentSizeCategoryName", size] + options
        app.launch()
        XCTAssertTrue(app.buttons[button].firstMatch.waitForExistence(timeout: 180), "no \(button)")
        return app
    }

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Scrolls the open sheet until the element can be pressed.
    @MainActor private func reach(_ app: XCUIApplication, _ element: XCUIElement) {
        let bars: CGFloat = any(app, "next-match").exists ? 160 : 110   // once he has retired there is only the tab bar
        for _ in 0..<60 {
            // what is behind the bars counts as hittable, so its middle must be between them
            let middle = element.exists ? element.frame.midY : .infinity
            if (130...app.frame.maxY - bars).contains(middle), element.isHittable { return }
            drag(app, (middle < app.frame.midY ? -1 : 1) * ((0...app.frame.maxY).contains(middle) ? 130 : 350))
        }
        XCTFail("cannot reach \(element)")
    }

    @MainActor private func toTop(_ app: XCUIApplication) {
        let title = any(app, "sheet-title")
        for _ in 0..<60 where title.frame.minY < 60 { drag(app, -480) }
    }

    @MainActor private func drag(_ app: XCUIApplication, _ points: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: points > 0 ? 0.8 : 0.3))   // the edge, away from sliders and buttons
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
    }

    /// With SHOTS set to a folder: pictures of the whole sheet, a screen at a time, and what Apple's accessibility check says.
    @MainActor private func shoot(_ app: XCUIApplication, _ name: String, title: String = "sheet-title", pages: Int = 30) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"].flatMap({ $0.isEmpty ? nil : URL(filePath: $0) }) else { return }
        RunLoop.current.run(until: .now + 3)   // the club logos arrive
        for page in 1...pages {
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appending(path: name + String(format: "-%02d.png", page)))
            let before = any(app, title).frame.minY
            drag(app, 480)
            RunLoop.current.run(until: .now + 1)
            if abs(any(app, title).frame.minY - before) < 60 { break }   // at the end the bars below still grow and shrink, which moves the page a little
        }
        try app.audit(name)
    }

    @MainActor private func choose(_ app: XCUIApplication, _ menu: String, _ option: String) {
        let row = any(app, "menu-" + menu)
        reach(app, row)
        row.tap()
        let item = app.buttons[option].firstMatch
        for _ in 0..<8 where !(item.waitForExistence(timeout: 1) && item.isHittable) {   // a long menu scrolls
            let from = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.6))
            from.press(forDuration: 0.02, thenDragTo: from.withOffset(.init(dx: 0, dy: -200)), withVelocity: 900, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(item.exists, "\(menu) has no \(option)")
        item.tap()
        wait(for: [expectation(for: NSPredicate(format: "value == %@", option), evaluatedWith: row)], timeout: 5)
    }

    @MainActor func testCreatingALeftFootedWingerIn2013() throws { try create("create", size: Self.usual) }
    @MainActor func testCreatingAPlayerAtTheLargestTextSize() throws { try create("create-largest", size: Self.largest) }

    /// The keyboard goes with return, with a short scroll, and with a tap on anything else. The tap still does its work.
    @MainActor func testTheKeyboardCloses() {
        let app = launch(["-career", "none"], size: Self.usual, waitFor: "Create your player")
        app.buttons["Create your player"].firstMatch.tap()
        let field = app.textFields["name"].firstMatch, keys = app.keyboards.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        continueAfterFailure = true
        func closes(_ how: String, _ close: () -> Void) {
            field.tap()
            XCTAssertTrue(keys.waitForExistence(timeout: 5), "no keyboard before: " + how)
            close()
            XCTAssertTrue(keys.waitForNonExistence(timeout: 3), "still open after: " + how)
        }
        closes("return") { field.typeText("Al\n") }
        func pull(_ points: CGFloat) {   // from above the keyboard
            let from = app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: 0.45))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: -points)), withVelocity: 900, thenHoldForDuration: 0.2)
        }
        closes("scroll") { pull(40) }
        toTop(app)
        closes("menu") { any(app, "menu-Nationality").tap() }
        app.coordinate(withNormalizedOffset: .init(dx: 0.03, dy: 0.12)).tap()   // closes the menu
        pull(180)   // or the slider is under the keyboard
        closes("slider") { XCTAssertLessThan(app.sliders.firstMatch.frame.maxY, keys.frame.minY); app.sliders.firstMatch.adjust(toNormalizedSliderPosition: 0.9) }
        toTop(app)
        closes("words") { app.staticTexts["sheet-title"].firstMatch.tap() }
        XCTAssertEqual(field.value as? String, "Al")
    }

    @MainActor private func create(_ name: String, size: String) throws {
        let app = launch(["-career", "none"], size: size, waitFor: "Create your player")
        app.buttons["Create your player"].firstMatch.tap()
        let field = app.textFields["name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        XCTAssertFalse(any(app, "menu-Side").exists, "a striker has no side")
        reach(app, field)
        field.tap()
        field.typeText("Lefty Jones\n")
        choose(app, "Position", "Winger")
        choose(app, "Side", "Left")
        choose(app, "Foot", "Left")
        for option in ["Inside Forward", "Wonderkid", "Historic · 2013"] {
            let row = any(app, "choice-" + option)
            reach(app, row)
            row.tap()
            XCTAssertTrue(row.isSelected, option)
        }
        toTop(app)
        try shoot(app, name)
        app.buttons["Start career"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Next year"].firstMatch.waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["Lefty Jones"].firstMatch.exists)
    }

    @MainActor func testANewCareerWarnsFirst() {
        let app = demo()
        func open() {
            app.buttons["Your player and settings"].firstMatch.tap()
            app.buttons["New career"].firstMatch.tap()
            XCTAssertTrue(app.alerts["Start a new career?"].waitForExistence(timeout: 5))
        }
        open()
        XCTAssertTrue(app.alerts.buttons["Export this career first"].exists)
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(canPlay(app))
        open()
        app.alerts.buttons["Replace this career"].tap()
        XCTAssertTrue(app.buttons["Replace and start"].waitForExistence(timeout: 20))
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Replace and start"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(canPlay(app), "looking at the new career lost the old one")
    }

    @MainActor func testTheAcademySheet() throws { try sheet("academy", main: "Join this academy") }
    @MainActor func testTheTrainingSheet() throws { try sheet("training", main: "Continue") }
    @MainActor func testTheEndOfSeasonSheet() throws { try sheet("offers", main: nil) }
    @MainActor func testTheReinventionSheet() throws { try sheet("reinvention", main: nil) }

    /// It stays until the button is pressed, and does not come back.
    @MainActor func testTheFirstTeamScreen() throws {
        for (name, size) in [("promotion", Self.usual), ("promotion-largest", Self.largest)] {
            let app = launch(["-until", "promotion"], size: size, waitFor: "Let's go"), title = any(app, "first-team")
            XCTAssertTrue(title.exists)
            app.swipeDown(velocity: .fast)
            XCTAssertTrue(title.exists, "it was swiped away")
            try shoot(app, name, title: "first-team")
            app.buttons["Let's go"].firstMatch.tap()
            XCTAssertTrue(title.waitForNonExistence(timeout: 10))
            XCTAssertTrue(any(app, "me").waitForExistence(timeout: 10))
        }
    }

    /// The card asks for nothing: changing the focus answers it, and so does playing on.
    @MainActor func testTheTrainingCheckIn() throws {
        for (name, size) in [("check-in", Self.usual), ("check-in-largest", Self.largest)] {
            let app = launch(["-until", "check-in"], size: size, waitFor: "next"), card = any(app, "check-in"), change = any(app, "change-focus")
            XCTAssertTrue(card.waitForExistence(timeout: 10))
            XCTAssertTrue(canPlay(app), "the card is in the way")
            try shoot(app, name, title: "me", pages: size == Self.usual ? 2 : 4)
            for _ in 0..<20 where any(app, "me").frame.minY < 60 { drag(app, -480) }
            if size == Self.usual {
                reach(app, change)
                change.tap()
                app.buttons["Passing"].firstMatch.tap()
                app.buttons["Vision"].firstMatch.tap()
            } else { app.buttons["next"].firstMatch.tap() }
            XCTAssertTrue(card.waitForNonExistence(timeout: 20))
        }
    }

    /// Swiped away, a sheet comes back from the Season screen and from the bar, on any tab.
    @MainActor private func sheet(_ what: String, main: String?) throws {
        for (name, size) in [(what, Self.usual), (what + "-largest", Self.largest)] {
            let app = launch(["-until", what], size: size, waitFor: "Decide later"), close = app.buttons["Decide later"].firstMatch
            if let main { XCTAssertTrue(app.buttons[main].firstMatch.waitForExistence(timeout: 10)) }
            if what == "training" {
                let group = app.buttons["Shooting"].firstMatch
                reach(app, group)
                group.tap()
                let row = any(app, "choice-Finishing")
                reach(app, row)
                row.tap()
                wait(for: [expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: row)], timeout: 10)
                toTop(app)
            }
            try shoot(app, name)
            if what == "offers" { toOffers(app); try shoot(app, name + "-offers") }

            toTop(app)
            let top = app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.08))
            top.press(forDuration: 0.05, thenDragTo: top.withOffset(.init(dx: 0, dy: 600)), withVelocity: 1500, thenHoldForDuration: 0)
            XCTAssertTrue(close.waitForNonExistence(timeout: 5), "the sheet cannot be swiped away")
            XCTAssertTrue(app.staticTexts["Decision waiting"].firstMatch.waitForExistence(timeout: 10))
            XCTAssertFalse(app.buttons["next"].firstMatch.exists, "the game can go on without the decision")
            if let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty { try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: name + "-waiting.png")) }
            app.tabBars.buttons["Career"].firstMatch.tap()
            app.buttons["choose"].firstMatch.tap()
            XCTAssertTrue(close.waitForExistence(timeout: 10), "the bar does not bring it back")
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 5))
            app.tabBars.buttons["Season"].firstMatch.tap()
            let again = app.buttons["Choose now"].firstMatch
            XCTAssertTrue(again.waitForExistence(timeout: 10))
            reach(app, again)
            again.tap()
            XCTAssertTrue(close.waitForExistence(timeout: 10), "the Season screen does not bring it back")
        }
    }

    /// Past the pages about the season, to what needs an answer.
    @MainActor private func toOffers(_ app: XCUIApplication) {
        let skip = app.buttons["skip-recap"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 10))
        skip.tap()
        XCTAssertTrue(skip.waitForNonExistence(timeout: 10))
    }

    /// Presses the real buttons: advice, a counter, a rejection, then a move, with the outcome shown each time.
    @MainActor func testTheOffersSayWhatHappened() throws {
        let app = launch(["-until", "offers"], waitFor: "Decide later"), note = any(app, "note")
        toOffers(app)
        func press(_ action: String) -> XCUIElement {
            let button = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", action)).firstMatch
            reach(app, button)
            button.tap()
            return button
        }
        func said(_ pattern: String) {
            wait(for: [expectation(for: NSPredicate(format: "exists == true AND label MATCHES %@", pattern), evaluatedWith: note)], timeout: 10)
            XCTAssertTrue(note.isHittable, "the outcome is out of sight")
        }
        func openDetails() {   // the other choices are inside each offer
            for index in 0..<8 {
                let more = app.descendants(matching: .any)["more-\(index)"].firstMatch
                guard more.exists else { continue }
                reach(app, more)
                more.tap()
            }
        }
        _ = press("cons")
        said(".+ sees you as .+")
        openDetails()
        _ = press("ctr-")
        said(".+ (withdrew their offer|refused to improve their terms|agreed to pay more: .+)\\.")
        XCTAssertFalse(app.buttons["cons"].exists, "there are no decisions left")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'push-' OR identifier BEGINSWITH 'ask-' OR identifier BEGINSWITH 'ctr-'")).firstMatch.exists)
        let gone = press("rej-").identifier
        said("You turned down .+\\.")
        XCTAssertFalse(gone.isEmpty)
        _ = press("acc-")
        XCTAssertTrue(app.alerts.buttons["Accept"].waitForExistence(timeout: 5), "accepting is not confirmed")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["Continue"].exists)
        _ = press("acc-")
        app.alerts.buttons["Accept"].tap()
        said("You .+ a week, .+")
        app.buttons["Continue"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Decide later"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(canPlay(app))
    }

    @MainActor func testRetiringIsConfirmed() throws { try retiring("retired", size: Self.usual) }
    @MainActor func testRetiringAtTheLargestTextSize() throws { try retiring("retired-largest", size: Self.largest) }

    /// Then the career is on one page, which is there again after the app was closed.
    @MainActor private func retiring(_ name: String, size: String) throws {
        let app = launch(["-until", "retire"], size: size, waitFor: "Decide later"), retire = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Retire'")).firstMatch
        toOffers(app)
        reach(app, retire)
        retire.tap()
        XCTAssertTrue(app.alerts["Retire from football?"].waitForExistence(timeout: 5))
        app.alerts.buttons["Retire"].tap()
        XCTAssertTrue(app.buttons["Decide later"].waitForNonExistence(timeout: 10))
        let legacy = any(app, "legacy")
        XCTAssertTrue(legacy.waitForExistence(timeout: 10))
        XCTAssertNotNil(legacy.label.range(of: "^Test Kid, .+\\. Legacy score \\d+$", options: .regularExpression), legacy.label)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "legacy-fact").allElementsBoundByIndex.map { String($0.label.prefix { $0 != "," }) }, ["Seasons", "Caps", "Peak overall", "Trophies", "Money saved"])
        try shoot(app, name, title: "legacy")
        let new = app.buttons["New career"].firstMatch
        reach(app, new)
        new.tap()
        XCTAssertTrue(app.alerts["Start a new career?"].waitForExistence(timeout: 5), "a new career is not confirmed")
        try answer(app, "Cancel", picture: name + "-question")
        let said = legacy.label
        XCUIDevice.shared.press(.home)
        RunLoop.current.run(until: .now + 4)   // it saves on the way out
        app.terminate()
        let again = launch(["-career", "saved"], size: size, waitFor: "New career")
        XCTAssertEqual(any(again, "legacy").label, said, "the page did not come back")
        reach(again, again.buttons["New career"].firstMatch)
        again.buttons["New career"].firstMatch.tap()
        try answer(again, "Replace this career")
        XCTAssertTrue(again.buttons["Replace and start"].waitForExistence(timeout: 20))
    }

    /// Presses a button of the alert. Very large text makes it scroll.
    @MainActor private func answer(_ app: XCUIApplication, _ choice: String, picture: String? = nil) throws {
        let alert = app.alerts.firstMatch, button = alert.buttons[choice]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        if let picture, let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty { try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: picture + ".png")) }
        for _ in 0..<8 where !button.isHittable { alert.swipeUp() }
        button.tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5), "\(choice) did nothing")
    }

    /// From the menu, also before there is a career.
    @MainActor func testTheCredits() throws {
        for (name, size) in [("about", Self.usual), ("about-largest", Self.largest)] {
            let app = launch(["-career", "none"], size: size, waitFor: "Create your player")
            app.buttons["Your player and settings"].firstMatch.tap()
            app.buttons["About the data"].firstMatch.tap()
            XCTAssertTrue(any(app, "credits").waitForExistence(timeout: 10))
            XCTAssertTrue(any(app, "credits").label.contains("Wikipedia, CC BY-SA"))
            XCTAssertTrue(app.links["Creative Commons BY-SA 4.0 licence"].exists || app.buttons["Creative Commons BY-SA 4.0 licence"].exists)
            try shoot(app, name)
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(any(app, "credits").waitForNonExistence(timeout: 5))
        }
    }

    @MainActor func testMoreAboutAnOffer() throws {
        for (name, size) in [("offer", Self.usual), ("offer-largest", Self.largest)] {
            let app = launch(["-until", "offers"], size: size, waitFor: "Decide later")
            toOffers(app)
            let bid = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'more-' AND label CONTAINS 'Transfer to'")).firstMatch
            reach(app, bid)
            bid.tap()
            XCTAssertTrue(any(app, "offer-fact").waitForExistence(timeout: 5))
            let facts = app.descendants(matching: .any).matching(identifier: "offer-fact").allElementsBoundByIndex.map(\.label)
            // his first offers come while he is on academy terms, so there is no wage to compare them with. test/bridge.js checks that line
            for (fact, pattern) in zip(facts, ["Rank among their earners, \\d+(st|nd|rd|th) of \\d+", "Bids so far, €.+", "They can spend, About €.+"]) {
                XCTAssertNotNil(fact.range(of: "^\(pattern)$", options: .regularExpression), fact)
            }
            XCTAssertEqual(facts.count, 3)
            for _ in 0..<8 where bid.frame.minY > 200 { drag(app, 130) }
            if let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty {
                for page in 1...(size == Self.usual ? 1 : 3) {
                    RunLoop.current.run(until: .now + 1)
                    try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: "\(name)-\(page).png"))
                    drag(app, 480)
                }
            }
        }
    }

    @MainActor func testClosingTheAppInTheMiddleOfADecision() {
        let app = launch(["-until", "offers"], waitFor: "Decide later")
        toOffers(app)
        let advice = app.buttons["cons"].firstMatch
        reach(app, advice)
        advice.tap()
        XCTAssertTrue(any(app, "note").waitForExistence(timeout: 10))
        XCUIDevice.shared.press(.home)
        RunLoop.current.run(until: .now + 4)   // it saves on the way out
        app.terminate()
        let again = launch(["-career", "saved"], waitFor: "Decide later")
        XCTAssertTrue(again.staticTexts["2026/27 season review"].waitForExistence(timeout: 10))
        toOffers(again)
        XCTAssertTrue(any(again, "decisions-left").waitForExistence(timeout: 10))
        XCTAssertEqual(any(again, "decisions-left").label, "Decisions left, 1")
    }
}

extension XCUIApplication {
    /// Prints what Apple's accessibility check says. The text of the header and of the bar above the tabs must pass; the rest is only printed,
    /// because the check also reports rows that are out of sight behind them, as the header itself is once the page has scrolled. Running out of time is forgiven: a slow Mac or a long sheet can cause that.
    @MainActor func audit(_ name: String) throws {
        let bar = descendants(matching: .any)["next-match"].firstMatch, match = bar.exists ? bar.label : ""
        do {
            try performAccessibilityAudit { issue in
                let text = issue.element?.label ?? "-"
                print("AUDIT \(name): \(issue.compactDescription) | \(text) | \(issue.element?.frame.integral ?? .zero)")
                let ours = ["TK", "Choose"].contains(text) || (text.wholeMatch(of: /\d{4}\/\d\d · (?!Week).+/) != nil && (issue.element?.frame.minY ?? 0) > 100) || (text.count > 3 && (issue.element?.frame.height ?? 0) < 60 && (match.hasPrefix(text) || match.hasSuffix(text)))   // taller than the bar: a row about the same club, behind it
                if ours, [.contrast, .dynamicType, .textClipped].contains(issue.auditType) { XCTFail("\(name): \(issue.compactDescription): \(text)") }
                return true
            }
        } catch let error as NSError where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56 {
            print("AUDIT \(name): timed out")
        }
    }
}

extension XCUIApplication {
    /// Scrolls to a name, taps it, comes back, and returns the title of the page that opened. at is where on the element to tap.
    @MainActor func page(behind element: XCUIElement, at: CGVector = .init(dx: 0.5, dy: 0.5)) -> String {
        let title = descendants(matching: .any)["page-title"].firstMatch
        for _ in 0..<60 {
            let y = element.frame.minY + element.frame.height * at.dy
            if (130...frame.maxY - 160).contains(y) { break }
            let from = coordinate(withNormalizedOffset: .init(dx: 0.9, dy: 0.5))   // away from the edges, which go back a page or grab the scroll bar
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(.init(dx: 0, dy: y < 130 ? 250 : -250)), withVelocity: 900, thenHoldForDuration: 0.2)
        }
        let label = element.label
        element.coordinate(withNormalizedOffset: at).tap()
        guard title.waitForExistence(timeout: 20) else { XCTFail("no page behind \(label)"); return "" }
        let name = title.label
        navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "\(name) did not close")
        return name
    }
}
