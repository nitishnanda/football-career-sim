import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

@MainActor struct TeamTests {
    private func opened() async -> Engine {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        return engine
    }

    @Test func theTeamArrivesWhole() async throws {
        let engine = await opened()
        await engine.start(Engine.demoPlayer)
        let child = try #require(try await engine.view("team") as TeamData?)
        #expect(child.squad.isEmpty && child.spot == nil && child.summary == nil && child.start == nil && child.empty != nil)   // no club yet

        await engine.playDemo()
        let team = try #require(try await engine.view("team") as TeamData?), season = try #require(engine.season)
        #expect(team.xi.count == 11)
        #expect(team.spot?.men.count == 2 && team.spot?.rows.map(\.label) == ["Overall", "Average rating", "Goals a game", "Assists a game"])
        let start = try #require(team.start)
        #expect(start.opp == season.next?.opp && (0...100).contains(start.pct))
        #expect(team.trust != nil && team.target?.goal == team.board)
        #expect(team.stats.map(\.label).prefix(4) == ["Won", "Drawn", "Lost", "Points"])
        #expect(team.squad.filter(\.me).map(\.name) == [season.player.name])
        #expect(team.comingUp.first?.opp == season.next?.opp)
        let last = try #require(season.last), newest = try #require(team.results.first)
        #expect([last.home, last.away].contains(newest.opp), "the newest result is not on top")
    }

    /// While he is in the U18s the tab opens on them, and the first team is one tap away.
    @Test func theU18sComeFirstWhileHeIsThere() async throws {
        let engine = await opened()
        await engine.playDemo(until: "u18")
        let young = try #require(try await engine.view("team") as TeamData?), first = try #require(try await engine.view("team", ["side": "first"]) as TeamData?)
        #expect(young.youth && young.inYouth && !first.youth && first.inYouth)
        #expect(young.squad.count == 21 && young.squad.filter(\.me).count == 1 && !first.squad.contains(where: \.me))
        let mate = try #require(young.squad.first { !$0.me && $0.did != nil })
        #expect(mate.did?.wholeMatch(of: /\d+ games?( · \d+ goals?)?( · \d+ assists?)? · \d\.\d\d/) != nil, "\(mate.did ?? "")")
        #expect(Page.man(mate.id, mate.name, me: mate.me) == nil, "one of the U18s has no page")
        #expect(young.comingUp.contains(where: \.home) && young.comingUp.contains { !$0.home })
        #expect(young.start != nil && young.target == nil && first.start == nil && first.trust == nil && first.idle == "You play for the U18s")
        let league = try #require(try await engine.view("league") as LeagueData?), season = try #require(engine.season)
        #expect(league.youth && league.name.hasPrefix("U18 ") && league.name == season.league)
        #expect(league.table.first(where: \.me)?.pts == season.table.first(where: \.me)?.pts)
        #expect(league.cups.isEmpty && !league.leaders.goals.isEmpty && !league.leaders.assists.isEmpty)
    }

    /// The clubs on the line: the fewest points on the left, the most on the right, none on top of another.
    @Test func theLineKeepsClubsApart() {
        #expect(ByPoints(points: [10, 20, 30], size: 40).spots(width: 340).map(\.x) == [20, 170, 320])
        #expect(ByPoints(points: [13, 15], size: 40).spots(width: 340).map(\.x) == [20, 320], "the line fills the width")
        for points in [[4], [7, 7, 7], [1, 2], [20, 21, 22, 40], [3, 30, 31, 32, 33], [9, 9, 10, 10, 10, 12], Array(20...43), (0..<24).map { 30 + $0 / 3 }] {
            for width in [361.0, 288] {
                for mine in points.indices {
                    let spots = ByPoints(points: points, mine: mine, size: 30).spots(width: width)
                    #expect(spots[mine].row == 0, "his club is not on the line")
                    #expect(spots.allSatisfy { $0.x >= 14.9 && $0.x <= width - 14.9 }, "\(points) \(spots)")
                    for i in spots.indices { for j in spots.indices where i < j {
                        #expect(spots[i].x <= spots[j].x + 0.01)
                        #expect(spots[i].row != spots[j].row || spots[j].x - spots[i].x >= 29, "\(i) and \(j) run into each other: \(points)")
                    } }
                }
            }
        }
        #expect(ByPoints(points: Array(20...43), size: 30).spots(width: 361).map(\.row).max()! <= 2, "a whole table takes too much height")
    }

    /// His club on top, then the clubs from the top to below it, the table with the last results, the top scorers and his own goals.
    @Test(arguments: [false, true]) func readsTheTable(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = await opened()
        await engine.playDemo()
        let league = try #require(try await engine.view("league") as LeagueData?), mine = try #require(league.mine), own = try #require(league.you)
        let read = try await reading(LeagueView().environment(engine), largestText: largestText, until: "Top scorers")
        for item in read { print("VOICEOVER league \(largestText ? "largest" : "usual"): \(item)") }
        let start = try #require(read.firstIndex { $0.hasPrefix("Your club is \(mine.place) of 20, with \(mine.pts) point") }, "\(read)")
        #expect(read[start].hasSuffix([mine.top, mine.next].compactMap(\.self).joined(separator: ". ")))
        #expect(read[start + 1].hasPrefix("From the top to the clubs below you: ") && read[start + 1].contains("your club"))
        #expect(read[(start + 2)..<(start + 22)].allSatisfy { $0.contains(/^Number \d+, .+, last results (won|drawn|lost)( (won|drawn|lost)){4}/) }, "\(read)")
        let scorers = Array(read.drop { $0 != "Top scorers" }.dropFirst())
        #expect(scorers.prefix(5).allSatisfy { $0.hasPrefix("Number ") })
        #expect(scorers.dropFirst(5).first == (league.leaders.goals.prefix(5).contains(where: \.me) ? nil : "You, \(own.goals) goal\(own.goals == 1 ? "" : "s")"))
    }

    /// Every cup of the country has a card, with its own draw or results.
    @Test func everyCupHasItsOwnDraw() async throws {
        let engine = await opened()
        await engine.playDemo()
        let cups = try #require(try await engine.view("league", ["tab": "cups"]) as LeagueData?).cups
        #expect(Set(cups.map(\.name)) == ["Champions League", "Europa League", "Conference League", "FA Cup", "League Cup", "EFL Trophy", "Community Shield", "UEFA Super Cup"])
        for cup in cups where !cup.name.contains("League") || cup.name == "League Cup" { #expect(cup.draw?.ties.isEmpty == false && !cup.rows.isEmpty, "\(cup.name)") }
        #expect(cups.first { $0.name == "Community Shield" }?.draw?.ties.first?.played == true)
    }

    /// What VoiceOver stops at, in its order: every row is one item.
    @Test(arguments: [false, true]) func readsEachRowAsOneItem(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = await opened()
        await engine.playDemo()
        let team = try #require(try await engine.view("team") as TeamData?), spot = try #require(team.spot)
        let read = try await reading(TeamView().environment(engine), largestText: largestText, until: "Full squad")
        for item in read { print("VOICEOVER team \(largestText ? "largest" : "usual"): \(item)") }
        func escaped(_ text: String) -> String { NSRegularExpression.escapedPattern(for: text) }
        let expected = [escaped(team.summary ?? "?"), "Squad", "Stats", "Fixtures", "\\d+ percent chance to start the next match\\. .+", "Next match: .+, (Home|Away|Neutral ground), .+", "Your spot", escaped("\(spot.men[0].name) \(spot.verb) \(spot.men[1].me ? "you" : spot.men[1].name) [\(spot.men[0].name), \(spot.men[1].name)]"),
                        "Overall: .+", "Average rating: .+", "Goals a game: .+", "Assists a game: .+", "Manager trust: .+, \\d+ out of 100", "Likely line-up", "Formation 4-2-3-1"]
            + team.xi.map { escaped("\($0.job), \($0.name)") + ".*, overall \($0.ovr)" } + [escaped("Board target: \(team.target?.goal ?? "?"). \(team.target?.now ?? "?")"), "Full squad, \(team.squad.count) players"]
        let start = try #require(read.firstIndex { $0 == team.summary }, "\(read)")
        let found = Array(read[start...].prefix(expected.count))
        try #require(found.count == expected.count, "\(read)")
        for (item, pattern) in zip(found, expected) { #expect(item.range(of: "^(\(pattern))$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        let bar = [engine.season?.player.club, "Your player and settings"]   // the navigation bar, which comes before or after the rest
        for item in read[..<start] + read[(start + expected.count)...] where !bar.contains(item) { Issue.record("one item too many: \(item)") }
    }

    // The next three are the ones in Tests.swift, which are private there.

    private func items(_ object: NSObject) -> [String] {
        if object.isAccessibilityElement {
            let actions = (object.accessibilityCustomActions ?? []).map(\.name)
            return [(object.accessibilityLabel ?? "") + (actions.isEmpty ? "" : " [\(actions.joined(separator: ", "))]")]   // what a swipe up or down offers
        }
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
