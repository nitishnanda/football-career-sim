import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

@MainActor struct SearchTests {
    private func opened() async -> Engine {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.playDemo()
        return engine
    }

    private func find(_ engine: Engine, _ query: String) async throws -> SearchData { try #require(try await engine.view("search", ["q": query]) as SearchData?) }

    @Test func everythingFoundHasAPage() async throws {
        let engine = await opened(), name = try #require(engine.season).player.name
        let found = try await find(engine, "a"), me = try #require(try await find(engine, name).players.first(where: \.me))
        #expect(found.players.count == 20 && found.clubs.count == 20)
        for man in found.players {
            let player = try #require(try await engine.view("player", ["id": "\(man.id ?? -1)", "name": man.name]) as PlayerData?)
            #expect(player.name == man.name && player.club.name == man.club && player.attributes.count == 6)
        }
        for link in found.clubs {
            let club = try #require(try await engine.view("club", ["id": "\(link.id)"]) as ClubData?)
            #expect(club.name == link.name && !club.squad.isEmpty)
        }
        #expect(me.id == nil)
        #expect((try await engine.view("player", ["name": name]) as PlayerData?)?.club.name == engine.season?.player.club)
        let browse = try #require(try await engine.view("browse") as BrowseData?)
        for place in browse.countries + browse.europe { #expect((try await engine.view("place", ["key": place.key]) as PlaceData?)?.name == place.name) }
    }

    @Test func aPageOfSomebodyWhoIsGoneSaysSo() async throws {
        try turnAccessibilityOn()
        let engine = await opened()
        let read = try await reading(page(.player(id: 3, name: "Nobody"), engine), largestText: false, until: "no longer")
        #expect(read.contains("Nobody is no longer in the game."))
    }

    /// What VoiceOver stops at on the two pages, in its order: every row is one item.
    @Test(arguments: [false, true]) func readsEachRowAsOneItem(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = await opened()
        func escaped(_ text: String) -> String { NSRegularExpression.escapedPattern(for: text) }
        func commas(_ text: String) -> String { escaped(text.replacing(" · ", with: ", ")) }
        func rows(_ facts: [Fact]) -> [String] { facts.map { escaped("\($0.label), \($0.value)") } }
        func tiles(_ facts: [Fact]) -> [String] { largestText ? rows(facts) : [facts.map { escaped("\($0.label) \($0.value)") }.joined(separator: ", ")] }

        let link = try #require(try await find(engine, "saka").players.first), player = try #require(try await engine.view("player", ["id": "\(link.id ?? -1)"]) as PlayerData?)
        let club = try #require(try await engine.view("club", ["id": "\(player.club.id)"]) as ClubData?)
        let ofPlayer = [commas("\(player.name), \(player.summary)"), commas("\(player.club.name), \(player.club.text)")] + rows(player.facts) + ["This season"] + tiles(player.stats) + rows(player.more)
            + ["Attributes"] + rows(player.attributes)
        let ofClub = [commas("\(club.name), \(club.summary)")] + tiles(club.stats) + rows(club.facts) + ["Next in the league"] + club.next.map { commas("\($0.name), \($0.text)") }
            + ["League results"] + club.results.map { "(Won|Drew|Lost) \($0.gf) to \($0.ga) against " + commas("\($0.name), \($0.text)") }
            + ["Squad"] + club.squad.map { escaped($0.name) + ", \($0.job), \($0.text), overall \($0.ovr)" }
        for (what, expected, last) in [(Page.player(id: link.id, name: link.name), ofPlayer, "Physical"), (.club(id: player.club.id, name: club.name), ofClub, club.squad.last!.name)] {
            let read = try await reading(page(what, engine), largestText: largestText, until: last)
            for item in read { print("VOICEOVER page \(largestText ? "largest" : "usual"): \(item)") }
            let start = try #require(read.firstIndex { $0.range(of: "^\(expected[0])$", options: .regularExpression) != nil }, "\(read)")
            #expect(read.count - start == expected.count, "\(read)")
            for (item, pattern) in zip(read[start...], expected) { #expect(item.range(of: "^\(pattern)$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        }
    }

    private func page(_ page: Page, _ engine: Engine) -> some View { NavigationStack { PageView(page: page) }.environment(engine) }

    // The next three are the ones in Tests.swift, which are private there.

    private func items(_ object: NSObject) -> [String] {
        if object.isAccessibilityElement { return [object.accessibilityLabel ?? ""] }
        if object.accessibilityElementsHidden || (object as? UIView)?.isHidden == true { return [] }
        if let inside = object.accessibilityElements { return inside.compactMap { $0 as? NSObject }.flatMap(items) }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 { return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(items) }
        return (object as? UIView)?.subviews.flatMap(items) ?? []
    }

    private func turnAccessibilityOn() throws {
        let path = "/usr/lib/libAccessibility.dylib", root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
        let library = try #require(dlopen(root + path, RTLD_NOW) ?? dlopen(path, RTLD_NOW))
        let set = try #require(dlsym(library, "_AXSSetAutomationEnabled"))
        unsafeBitCast(set, to: (@convention(c) (Int32) -> Void).self)(1)
    }

    private func reading(_ view: some View, largestText: Bool, until text: String) async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !read.contains(where: { $0.contains(text) }) {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }
}
