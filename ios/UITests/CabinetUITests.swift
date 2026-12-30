import XCTest

/// The trophy cabinet opens from the career and shows a place for every prize, won or not.
final class CabinetUITests: XCTestCase {
    @MainActor func testTrophyCabinet() throws {
        let app = XCUIApplication()
        // TEST_RUNNER_SAVED takes a career put in the demo folder, for a screenshot with trophies in it
        app.launchArguments = ["-demo", "-tab", "career"] + (ProcessInfo.processInfo.environment["SAVED"] == nil ? [] : ["-career", "saved"])
        app.launch()
        let link = app.buttons["Trophy cabinet"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 60))
        for _ in 0..<12 where !link.isHittable { app.swipeUp() }
        link.tap()
        XCTAssertTrue(app.descendants(matching: .any)["prize"].firstMatch.waitForExistence(timeout: 20))
        attach(app, "cabinet")
        app.swipeUp()
        attach(app, "cabinet-2")
        app.swipeUp()
        attach(app, "cabinet-3")
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"] else { return }
        try? app.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: "\(name).png"))
    }
}
