import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

/// The match report, and what VoiceOver stops at in each part of it.
@MainActor struct MatchTests {
    private func played() async throws -> (Engine, MatchData) {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.playDemo()
        return (engine, try #require(try await engine.view("match") as MatchData?))
    }

    @Test func theReportArrivesWhole() async throws {
        let (engine, match) = try await played(), season = try #require(engine.season), last = try #require(season.last)
        #expect(match.score.report == last.report)
        #expect(match.score.hg == last.hg)
        #expect(match.score.ag == last.ag)
        let goals = match.events.filter { $0.kind == "goal" }.count
        #expect(goals == last.hg + last.ag)
        #expect(match.teams.map(\.name) == [last.home, last.away])
        #expect(match.teams.allSatisfy { $0.men.filter { !$0.sub }.count == 11 })
        #expect(match.stats.contains { $0.label == "Expected goals" })
        #expect(season.recent.count > 4)
        #expect(season.recent.allSatisfy { $0.report != nil })
    }

    /// Playing on with a report open must not swap it for another match.
    @Test func aReportStaysTheSameMatch() async throws {
        let (engine, match) = try await played()
        await engine.act("next")
        let same = try #require(try await engine.view("match", ["key": match.score.report]) as MatchData?)
        #expect(same.score.report == match.score.report)
        #expect(engine.season?.last?.report != match.score.report)
        #expect(try await engine.view("match", ["key": "gone"]) as MatchData? == nil)
    }

    @Test(arguments: MatchPage.Part.allCases, [false, true]) func readsEachRowAsOneItem(part: MatchPage.Part, largestText: Bool) async throws {
        try turnAccessibilityOn()
        let (engine, _) = try await played()
        var match = try #require(try await engine.view("match") as MatchData?)
        for older in try #require(engine.season).recent where match.breakdown == nil {   // one he played in
            let key = try #require(older.report)
            match = try #require(try await engine.view("match", ["key": key]) as MatchData?)
        }
        let breakdown = try #require(match.breakdown)
        let read = try await reading(NavigationStack { ScrollView { VStack { MatchPage(match: match, part: part) } } }.environment(engine), largestText: largestText)
        for item in read { print("VOICEOVER match \(part.rawValue) \(largestText ? "largest" : "usual"): \(item)") }
        #expect(!read.contains(""), "something has no name")
        let score = match.score, about = score.title.replacing(" · ", with: ", ") + ", " + score.status
        let start = about + ". \(score.home) \(score.hg), \(score.away) \(score.ag)"
        #expect(read.contains { $0.hasPrefix(start) })
        switch part {
        case .overview:
            let goals = match.events.filter { $0.kind == "goal" }.count
            #expect(read.filter { $0.contains(", goal for ") }.count == goals)
            for row in breakdown.rows {
                let line = row.label + ", " + row.shown
                #expect(read.filter { $0 == line }.count == 1, "\(line) is not one item")
            }
            let mine = try #require(match.mine), numbers = (mine.top + mine.rest).map { "\($0.label), \($0.value)" }
            #expect(mine.top.map(\.label) == ["Shots", "On target", "xG", "xA"])
            #expect(Array(read.drop { $0 != "Your match" }.dropFirst().prefix(numbers.count)) == numbers)
            // his own rating opens the card, and the best player has a card of his own under the breakdown
            let best = try #require(match.best)
            let order = ["Your rating", "Your rating, \(breakdown.rating.rating)", breakdown.rows[0].label + ", " + breakdown.rows[0].shown, "How it adds up", "Best on the pitch", "Best on the pitch: \(best.name), \(best.rating.rating)"]
            #expect(read.filter(order.contains) == order)
            let touches = try #require(match.touches)
            #expect(touches.goals.count == score.goals)
            #expect(touches.assists.count == score.assists)
            let after = read.drop { !$0.hasPrefix("Best on the pitch: ") }.dropFirst()
            #expect(after.first == "Touch map")
            #expect(after.filter { $0.hasPrefix("Drawing of your touches") }.count == 1)
            #expect(Array(after.suffix(touches.facts.count)) == touches.facts.map { "\($0.label), \($0.value)" })
        case .teams:
            let men = match.teams.flatMap(\.men).count
            #expect(read.filter { $0.contains(", rating ") }.count == men)
        case .stats:
            for stat in match.stats {
                let line = "\(stat.label): \(score.home) \(stat.home), \(score.away) \(stat.away)"
                #expect(read.contains(line))
            }
        }
    }

    /// A career whose last four matches are one with a goal and an assist, one with neither, one with a goal and one with an assist.
    private func scored() async throws -> (Engine, SeasonData) {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.start(["name": "Test Kid", "nat": "England", "pos": "AM", "side": "R", "arch": "random", "foot": "Right", "ht": 182, "frame": "Athletic", "tier": 3, "seed": "goals23"])
        for _ in 0..<400 {   // the matches change with the game, so it plays on until they come up
            let season = try #require(engine.season)
            let last = season.recent.prefix(4)
            if last.allSatisfy({ $0.rating != nil }), Set(last.map { [$0.goals > 0, $0.assists > 0] }).count == 4 { return (engine, season) }   // he played in all four
            if season.promotion != nil { await engine.act("promo") }
            else if let waiting = season.pending { if waiting == "offers" { await engine.act("acc", 0) } else { await engine.act(waiting == "academy" ? "sign" : "cont") } }
            else { await engine.act(season.phase == "youth" ? "yr" : "next") }
        }
        throw CancellationError()
    }

    private func words(_ goals: Int, _ assists: Int) -> String {
        [(goals, "goal"), (assists, "assist")].filter { $0.0 > 0 }.map { "\($0) \($1)" + ($0 == 1 ? "" : "s") }.joined(separator: ", ")
    }

    @Test(arguments: [false, true]) func saysMyGoalsAndAssists(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let (engine, season) = try await scored(), last = try #require(season.last), recent = season.recent.prefix(4)
        let screen = try await reading(SeasonView().environment(engine), largestText: largestText, until: "Around the leagues")
        let rows = screen.filter { $0.hasPrefix("Won ") || $0.hasPrefix("Drew ") || $0.hasPrefix("Lost ") }
        #expect(rows.count == 4)
        for (row, match) in zip(rows, recent) {
            let did = words(match.goals, match.assists), rating = try #require(match.rating).rating
            #expect(row.hasSuffix((did.isEmpty ? "" : ". " + did) + ". Your rating " + rating), "\(row)")
            #expect(row.contains("goal") == (match.goals > 0), "\(row)")
            #expect(row.contains("assist") == (match.assists > 0), "\(row)")
        }
        let rating = try #require(last.rating).rating
        func at(_ minutes: String?, _ count: Int, _ word: String) -> String {
            minutes.map { ". \(count) \(word)\(count == 1 ? ", minute" : "s, minutes") " + $0.replacing("'", with: "") } ?? ""
        }
        #expect(last.goalsAt?.split(separator: ", ").count ?? 0 == last.goals && last.assistsAt?.split(separator: ", ").count ?? 0 == last.assists)
        let own = last.you + at(last.goalsAt, last.goals, "goal") + at(last.assistsAt, last.assists, "assist") + ". Your rating " + rating
        #expect(screen.contains { $0.hasPrefix("Last match, ") && $0.hasSuffix(". " + own + ". Match report") })

        for row in recent {
            let key = try #require(row.report), rating = try #require(row.rating).rating, did = words(row.goals, row.assists)
            let match = try #require(try await engine.view("match", ["key": key]) as MatchData?)
            #expect(match.score.goals == row.goals)
            #expect(match.score.assists == row.assists)
            func read(_ part: MatchPage.Part) async throws -> [String] { try await reading(NavigationStack { ScrollView { VStack { MatchPage(match: match, part: part) } } }.environment(engine), largestText: largestText) }
            let overview = try await read(.overview)
            #expect(overview.contains(match.score.you + at(match.score.goalsAt, match.score.goals, "goal") + at(match.score.assistsAt, match.score.assists, "assist") + ". Your rating " + rating))
            #expect(overview.filter { $0.contains(", Test Kid (you). ") }.count == row.goals)
            #expect(overview.filter { $0.contains(". Assist: Test Kid (you). ") }.count == row.assists)
            let teams = try await read(.teams), me = try #require(teams.first { $0.hasPrefix("Test Kid (you), ") })
            #expect(did.isEmpty ? !me.contains("goal") && !me.contains("assist") : me.contains(". " + did + ", Overall "), "\(me)")
        }
    }

    // the same three helpers as VoiceOverTests, which keeps them to itself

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

    private func reading(_ view: some View, largestText: Bool, until: String = "Overview") async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !read.contains(until) {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }
}
