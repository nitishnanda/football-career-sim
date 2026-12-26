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
            // his own rating opens the card, and the best player has a card of his own under the breakdown
            let best = try #require(match.best)
            let order = ["Your rating", "Your rating, \(breakdown.rating.rating)", breakdown.rows[0].label + ", " + breakdown.rows[0].shown, "How it adds up", "Best on the pitch", "Best on the pitch: \(best.name), \(best.rating.rating)"]
            #expect(read.filter(order.contains) == order)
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

    private func reading(_ view: some View, largestText: Bool) async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !read.contains("Overview") {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }
}
