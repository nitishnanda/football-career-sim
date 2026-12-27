import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

/// What VoiceOver stops at on the Career screen, in its order.
@MainActor struct CareerTests {
    private func engine(until: String? = nil) async throws -> Engine {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.playDemo(until: until)
        return engine
    }

    // the same three helpers as VoiceOverTests, which keeps them to itself
    private func items(_ object: NSObject) -> [String] {
        if object.isAccessibilityElement { return [[object.accessibilityLabel, object.accessibilityValue].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ": ")] }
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

    private func reading(_ engine: Engine, largestText: Bool) async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: CareerView().environment(engine))
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !read.contains("Show childhood seasons") {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }

    /// A young player in his first season, and a veteran with trophies. Every row is one item, and nothing else is read.
    @Test(arguments: [nil, "retire"], [false, true]) func readsEachRowAsOneItem(until: String?, largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = try await engine(until: until), career = try #require(try await engine.view("career") as CareerData?)
        let read = try await reading(engine, largestText: largestText)
        for item in read { print("VOICEOVER career \(largestText ? "largest" : "usual"): \(item)") }
        if until != nil { #expect(!career.trophies.isEmpty) }   // the young player has one in some worlds
        let one = "[\\d.,]+", season = "20\\d\\d/\\d\\d, .+, (1 app|(?!1 )\\d+ apps), (1 goal|(?!1 )\\d+ goals), (1 assist|(?!1 )\\d+ assists), (rating [\\d.]+|no rating)"
        let club = "Club career, Apps \\d+, Goals \\d+, Assists \\d+, Rating [\\d.]+, Minutes [\\d,]+", country = career.country.caps == 0 ? "No matches for England yet" : "My country, Caps \\d+, Goals \\d+, Assists \\d+, Rating [\\d.]+"
        var grid: [String] = []
        for (kind, title) in [("trophy", "Team"), ("award", "Personal")] {
            let won = career.trophies.filter { $0.kind == kind }
            if !won.isEmpty { grid.append("\(title), \(won.reduce(0) { $0 + $1.count }) in all") }
            grid += won.map { "\($0.name), won (once|\\d+ times): collapsed" }
        }
        let expected = ["20\\d\\d/\\d\\d · Season \\d+", "Test Kid, overall \\d\\d\\. .+, Age \\d\\d, England", "Attributes"] + career.attributes.map { "\($0.label): \\d+, collapsed" }
            + ["When you peak"] + (largestText && (engine.season?.player.age ?? 0) >= 16 ? ["You, \\d\\d"] : [])
            + career.peaks.map { "\($0.label), best from age \\d\\d to \\d\\d\\. (Still to come|Behind you|You are there now, at \\d\\d)" }
            + ["Contract", "Wage, €\(one)k a week", "Runs until, 20\\d\\d", "Market value, €\(one)[Mk]", "Trophies"]
            + (career.trophies.isEmpty ? ["Nothing won yet"] : grid)
            + ["Club career", club, "My country", country, "Season by season"] + career.seasons.filter { $0.ovr != nil }.map { _ in season + ": collapsed" } + ["Show childhood seasons"]
        let start = try #require(read.firstIndex { $0.contains(" · Season ") }, "\(read)"), found = Array(read[start...].prefix(expected.count))
        try #require(found.count == expected.count, "\(read)")
        for (item, pattern) in zip(found, expected) { #expect(item.range(of: "^(\(pattern))$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        let bar = ["Career", "Your player and settings"]
        for item in read[..<start] + read[(start + expected.count)...] where !bar.contains(item) { Issue.record("one item too many: \(item)") }
    }

    private static let half = #"{"name":"%","apps":12,"goals":7,"assists":1,"cleanSheets":3,"minutes":1040,"avg":7.254,"won":8,"drawn":1,"lost":3}"#
    private static let bare = #"{"name":"Before 2031/32","apps":90,"goals":40,"assists":11,"cleanSheets":null,"minutes":null,"avg":7.1,"won":null,"drawn":null,"lost":null}"#

    /// A career with older seasons that only have totals: every line says what it knows, and a goalkeeper hears clean sheets.
    @Test(arguments: [false, true], [false, true]) func readsTheStats(keeper: Bool, largestText: Bool) async throws {
        try turnAccessibilityOn()
        func line(_ name: String) -> String { Self.half.replacing("%", with: name) }
        let opponents = (1...12).map { line("Club \($0)") }.joined(separator: ",")
        let json = #"{"keeper":\#(keeper),"since":"2031/32","total":\#(line("Club career")),"sections":[{"key":"competition","title":"By competition","rows":[\#(line("FA Cup"))],"before":\#(Self.bare)},"#
            + #"{"key":"opponent","title":"By opponent","rows":[\#(opponents)],"before":null}],"records":[{"label":"Debut","value":"2029/30","text":"For Arsenal. The match was not saved"},{"label":"Hat-tricks","value":"2","text":null}]}"#
        let stats = try JSONDecoder().decode(StatsData.self, from: Data(json.utf8))
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: ScrollView { VStack { StatsContent(stats: stats) } })
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where read.last?.hasPrefix("Hat-tricks") != true { try await Task.sleep(for: .milliseconds(100)); read = items(window) }
        for item in read { print("VOICEOVER stats \(largestText ? "largest" : "usual"): \(item)") }
        let did = keeper ? "3 clean sheets" : "7 goals, 1 assist", full = ", 12 apps, \(did), 1,040 minutes, rating 7.25, won 8, drawn 1, lost 3"
        #expect(read.contains("FA Cup" + full))
        #expect(read.contains("Before 2031/32, 90 apps, " + (keeper ? "" : "40 goals, 11 assists, ") + "rating 7.10"))
        #expect(read.filter { $0.hasPrefix("Club ") && $0.hasSuffix(full) }.count == 10, "\(read)")
        #expect(read.contains("Show all 12") && read.contains("Debut, 2029/30, For Arsenal. The match was not saved") && read.contains("Hat-tricks, 2"))
        #expect(read.contains { $0.hasPrefix("The breakdown starts from 2031/32.") })
        #expect(!read.contains { $0.contains("G") && $0.count < 3 }, "the column titles are read")
    }

    /// Every kind of trophy the game can send has an icon that exists.
    @Test func everyTrophyHasAnIcon() {
        for key in ["ucl", "wc", "euro", "league", "uel", "cup", "bdo", "kopa", "gboy", "yashin", "gboot", "potsn", "trophy", "award"] {
            for kind in ["trophy", "award"] {
                let icon = CareerData.Trophy(key: key, name: "", kind: kind, count: 1, won: []).icon
                #expect(UIImage(systemName: icon) != nil, "\(key): \(icon)")
            }
        }
    }

    /// A full cabinet: two sections with their totals, and every trophy once.
    @Test(arguments: [false, true]) func readsAFullTrophyGrid(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let team = ["Champions League", "World Cup", "Premier League", "FA Cup"], own = ["Ballon d'Or", "Golden Boot"]
        let trophies = team.map { CareerData.Trophy(key: "cup", name: $0, kind: "trophy", count: 2, won: [.init(league: nil, seasons: ["2030/31", "2031/32"])]) }
            + own.map { CareerData.Trophy(key: "gboot", name: $0, kind: "award", count: 1, won: [.init(league: "Premier League", seasons: ["2030/31"])]) }
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: ScrollView { Trophies(trophies: trophies) })
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where read.last?.hasPrefix("Golden Boot") != true { try await Task.sleep(for: .milliseconds(100)); read = items(window) }
        #expect(read == ["Trophies", "Team, 8 in all"] + team.map { "\($0), won 2 times: collapsed" } + ["Personal, 2 in all"] + own.map { "\($0), won once: collapsed" })
    }

    /// A goalkeeper's groups have nothing inside, and a child has no seasons, contract or trophies yet.
    @Test func aChildAndAGoalkeeperCanBeRead() async throws {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.start(["name": "Keeper", "nat": "Spain", "pos": "GK", "tier": 3, "seed": "gk"])
        let child = try #require(try await engine.view("career") as CareerData?)
        #expect(child.attributes.count == 6 && child.attributes.allSatisfy(\.parts.isEmpty))
        #expect(child.seasons.isEmpty && child.contract.wage == nil && child.when == "Age 7")
    }
}
