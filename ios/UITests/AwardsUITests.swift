import XCTest

/// The awards night: three taps open the first three places, then the other prizes show and Continue leaves.
/// With SHOTS set to a folder it also leaves a picture of the night once it is open.
final class AwardsUITests: XCTestCase {
    @MainActor func testTheNightIsOpenedAndLeft() throws {
        continueAfterFailure = false
        let app = XCUIApplication(), next = app.buttons["night-next"].firstMatch
        app.launchArguments = ["-demo", "-until", "awards"]
        app.launch()
        XCTAssertTrue(next.waitForExistence(timeout: 300))
        for _ in 0..<3 { next.tap() }
        XCTAssertEqual(next.label, "Continue")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Kopa Trophy' OR label CONTAINS 'Golden Boy'")).firstMatch.exists)
        if let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty {
            RunLoop.current.run(until: .now + 1)
            try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: "04-awards-open.png"))
        }
        next.tap()
        XCTAssertTrue(next.waitForNonExistence(timeout: 10))
    }
}
