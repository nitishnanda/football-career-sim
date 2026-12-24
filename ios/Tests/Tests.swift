import Foundation
import Testing
@testable import FootballCareer

private func folder() -> URL { .temporaryDirectory.appending(path: UUID().uuidString) }

struct SaveStoreTests {
    @Test func keepsTheLastThreeNewestFirst() async throws {
        let place = folder(), store = SaveStore(folder: place)
        #expect(await store.all().isEmpty)
        for n in 1...5 { try await store.write("save \(n)") }
        #expect(await store.all() == ["save 5", "save 4", "save 3"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: place.path).sorted() == ["career.1.sav", "career.2.sav", "career.sav"])
        #expect(await SaveStore(folder: place).all().first == "save 5")
    }

    @Test func aLostNewestSaveLeavesTheOneBefore() async throws {
        let place = folder(), store = SaveStore(folder: place)
        for n in 1...3 { try await store.write("save \(n)") }
        try FileManager.default.removeItem(at: place.appending(path: "career.sav"))
        #expect(await store.all() == ["save 2", "save 1"])
        try await store.write("save 4")
        #expect(await store.all().first == "save 4")
    }
}

@MainActor struct EngineTests {
    private func player(_ seed: String) -> [String: Any] { Engine.demoPlayer.merging(["seed": seed]) { $1 } }

    @Test func aCareerIsSavedAndComesBack() async throws {
        let place = folder(), engine = Engine(store: SaveStore(folder: place))
        await engine.boot()
        #expect(engine.status == .ready)
        #expect(engine.season == nil)
        await engine.start(player("saved"))
        await engine.act("yr")
        await engine.settle()
        #expect(engine.season?.player.age == 8)

        let again = Engine(store: SaveStore(folder: place))
        await again.boot()
        #expect(again.season?.player.name == "Test Kid")
        #expect(again.season?.player.age == 8)
    }

    @Test func aDamagedNewestSaveFallsBackToTheOneBefore() async throws {
        let store = SaveStore(folder: folder()), engine = Engine(store: store)
        await engine.boot()
        await engine.start(player("damaged"))
        await engine.settle()
        try await store.write("Z1:broken")
        let again = Engine(store: store)
        await again.boot()
        #expect(again.status == .ready)
        #expect(again.season?.player.age == 7)
        #expect(again.message == nil)
    }

    @Test func aCrashBringsBackTheLastSave() async throws {
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        await engine.start(player("crash"))
        await engine.act("yr")
        await engine.settle()
        let before = engine.revision
        let process = try #require(engine.webView.value(forKey: "_webProcessIdentifier") as? Int32)
        #expect(process > 0)
        kill(process, SIGKILL)
        for _ in 0..<600 where engine.revision == before || engine.status != .ready { try await Task.sleep(for: .milliseconds(50)) }
        #expect(engine.revision > before)
        #expect(engine.status == .ready)
        #expect(engine.season?.player.age == 8)
        await engine.act("yr")
        #expect(engine.season?.player.age == 9)
    }

    @Test func unknownCallsAndBadFilesAreRefused() async throws {
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        await #expect(throws: (any Error).self) { try await engine.send("reset") }
        await engine.start(player("refused"))
        await engine.importCareer("not a save")
        #expect(engine.message == "That file is not a career save.")
        #expect(engine.season?.player.name == "Test Kid")
    }

    @Test func aSeasonPlaysThroughWithProgress() async throws {
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        await engine.playDemo()
        #expect(engine.season?.phase == "play")
        #expect(engine.season?.next != nil)
        await engine.playSeason()
        #expect(engine.season?.pending == "offers")
        #expect(engine.progress == nil)
        #expect(!engine.busy)
    }
}
