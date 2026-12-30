import XCTest

/// Export career saves a file in Files, and Import career opens it again.
/// With SHOTS set to a folder it also leaves pictures of the two pickers.
final class FileUITests: XCTestCase {
    @MainActor func testExportAndImportThroughFiles() throws {
        continueAfterFailure = false
        let app = XCUIApplication(), menu = app.buttons["Your player and settings"].firstMatch
        app.launchArguments = ["-demo"]
        app.launch()
        XCTAssertTrue(app.buttons["next"].firstMatch.waitForExistence(timeout: 180))

        menu.tap()
        app.buttons["Export career"].firstMatch.tap()
        let save = app.buttons.matching(NSPredicate(format: "label IN {'Save', 'Move'}")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 30), "Files did not open")
        try shoot("02-files-export")
        save.tap()
        let replace = app.buttons["Replace"].firstMatch   // a file of an earlier run has the same name
        if replace.waitForExistence(timeout: 3) { replace.tap() }
        XCTAssertTrue(menu.waitForExistence(timeout: 30))

        menu.tap()
        app.buttons["Import career"].firstMatch.tap()
        app.alerts.buttons["Choose a file"].tap()
        let file = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Test Kid'")).matching(NSPredicate(format: "elementType == %d", XCUIElement.ElementType.cell.rawValue)).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 30), "the exported file is not in Files")
        try shoot("02-files-import")
        file.tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 3), "the import was refused")
    }

    @MainActor private func shoot(_ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["SHOTS"], !folder.isEmpty else { return }
        RunLoop.current.run(until: .now + 2)
        try XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(filePath: folder).appending(path: name + ".png"))
    }
}
