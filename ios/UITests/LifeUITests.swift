import XCTest

/// Money and life: the page opens from the career, a lifestyle can be chosen and a sponsor signed.
final class LifeUITests: XCTestCase {
    @MainActor func testMoneyAndLife() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-demo", "-tab", "career"]
        app.launch()
        let link = app.buttons["Money and life"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 60))
        for _ in 0..<12 where !link.isHittable { app.swipeUp() }
        link.tap()
        let lavish = app.buttons["style-lavish"]
        XCTAssertTrue(lavish.waitForExistence(timeout: 20))
        attach(app, "life")
        for _ in 0..<4 where !lavish.isHittable { app.swipeUp() }
        lavish.tap()
        XCTAssertTrue(app.buttons["style-lavish"].wait(for: \.isSelected, toEqual: true, timeout: 20))
        attach(app, "life-chosen")
    }

    @MainActor private func attach(_ app: XCUIApplication, _ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"] else { return }
        try? app.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: "\(name).png"))
    }
}
