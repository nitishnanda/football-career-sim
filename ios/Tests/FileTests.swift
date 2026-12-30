import Foundation
import Testing
@testable import FootballCareer

/// What Export writes to a file, read back by Import into a fresh install, is the same career.
@MainActor @Test func aCareerSurvivesTheTripThroughAFile() async throws {
    func fresh() async -> Engine {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        return engine
    }
    let from = await fresh()
    await from.playDemo(until: nil, keeper: false)
    let exported = try #require(await from.exportCareer())
    let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".txt")
    try Data(exported.utf8).write(to: url)

    let to = await fresh()
    await to.importCareer(try String(contentsOf: url, encoding: .utf8))
    #expect(to.message == nil)
    #expect(to.season?.player.name == from.season?.player.name)
    #expect(to.season?.when == from.season?.when)
    // loading fills in the contract years a new world leaves out, once. From then on the text does not change
    let settled = try #require(await to.exportCareer()), again = await fresh()
    await again.importCareer(settled)
    #expect(await again.exportCareer() == settled)

    await to.importCareer("not a career")
    #expect(to.message == "That file is not a career save.")
    #expect(await to.exportCareer() == settled)   // and nothing changed
}
