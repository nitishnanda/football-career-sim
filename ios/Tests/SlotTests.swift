import Foundation
import Testing
@testable import FootballCareer

struct SlotTests {
    private func folder() -> URL { .temporaryDirectory.appending(path: UUID().uuidString).appending(path: "Career") }

    @Test func anOldCareerIsSlotOneAndNoSlotTouchesAnother() async throws {
        let place = folder()
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        try Data("old career".utf8).write(to: place.appending(path: "career.sav"))
        let store = SaveStore(folder: place)
        #expect(await store.slot == 1)
        #expect(await store.all() == ["old career"])
        try await store.use(2)
        #expect(await store.all().isEmpty)
        try await store.write("second")
        #expect(try String(contentsOf: place.appending(path: "career.sav"), encoding: .utf8) == "old career")
        // the choice stays after the app is closed
        let again = SaveStore(folder: place)
        #expect(await again.slot == 2)
        #expect(await again.all() == ["second"])
        try await again.delete(2)   // the slot in play is never deleted
        #expect(await again.all() == ["second"])
        try await again.use(1)
        try await again.delete(2)
        #expect(await again.list().map(\.label) == ["Saved career", nil, nil, nil])
        #expect(await again.all() == ["old career"])
    }
}
