import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

/// What VoiceOver stops at on the Career screen, in its order.
@MainActor struct CareerTests {
    private func engine(until: String? = nil, keeper: Bool = false) async throws -> Engine {
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.playDemo(until: until, keeper: keeper)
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

    private func chase(_ career: CareerData, _ title: String, broken: Bool) -> [String] {
        let rows = career.chase.filter { $0.broken == broken }.map { "\($0.title), \($0.mine) / \($0.target), .+" }
        return rows.isEmpty ? [] : [title] + rows
    }

    private func turnAccessibilityOn() throws {
        let path = "/usr/lib/libAccessibility.dylib", root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
        let library = try #require(dlopen(root + path, RTLD_NOW) ?? dlopen(path, RTLD_NOW))
        let set = try #require(dlsym(library, "_AXSSetAutomationEnabled"))
        unsafeBitCast(set, to: (@convention(c) (Int32) -> Void).self)(1)
    }

    /// The whole tab, or only its content with a career that was made up.
    private func reading(_ engine: Engine, _ career: CareerData? = nil, largestText: Bool) async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: Group { if let career { ScrollView { VStack { CareerContent(career: career) } } } else { CareerView() } }.environment(engine))
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !read.contains("Contract and transfers") {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }

    /// A young player in his first season, a veteran with trophies and a goalkeeper. Every season on the line is one item with its age and overall, and nothing else is read.
    @Test(arguments: [(nil, false), ("retire", false), ("retire", true)] as [(String?, Bool)], [false, true]) func readsThePageInOrder(who: (until: String?, keeper: Bool), largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = try await engine(until: who.until, keeper: who.keeper), career = try #require(try await engine.view("career") as CareerData?)
        let read = try await reading(engine, largestText: largestText)
        for item in read { print("VOICEOVER career \(largestText ? "largest" : "usual"): \(item)") }
        #expect(career.keeper == who.keeper)
        let line = Array(career.seasons.filter { $0.ovr != nil }.reversed()), now = try #require(line.last)
        let counted = "(1 app|(?!1 )\\d+ apps), " + (who.keeper ? "(1 clean sheet|(?!1 )\\d+ clean sheets)" : "(1 goal|(?!1 )\\d+ goals), (1 assist|(?!1 )\\d+ assists)")
        let tiles = who.keeper ? ["Apps", "Clean sheets", "Rating"] : ["Apps", "Goals", "Assists", "Rating"]
        var grid: [String] = []
        for (kind, title) in [("trophy", "Team"), ("award", "Personal")] {
            let won = career.trophies.filter { $0.kind == kind }
            if !won.isEmpty { grid.append("\(title), \(won.reduce(0) { $0 + $1.count }) in all") }
            grid += won.map { "\($0.name), won (once|\\d+ times): collapsed" }
        }
        let expected = ["Test Kid, \(career.position), England(, Injured, \\d+ matchdays? out)?, overall \(career.ovr)" + career.attributes.map { ", \($0.label) \($0.value)" }.joined(), "Overall \(now.ovr ?? 0) in \(now.season), ((up|down) \\d+|no change) since 20\\d\\d/\\d\\d\\. Peak so far \(career.peak)"]
            + line.map { "\($0.season), age \($0.age), overall \($0.ovr ?? 0)" }
            + ["\(now.season), age \(now.age), .+, \(counted), (rating [\\d.]+|no rating)(\\. Won .+)?", "Season by season", "(Show, )?Appearances"]
            + line.map { "\($0.season): \\d+ Appearances" }
            + (career.rivals.isEmpty ? [] : ["Rivals"] + career.rivals.map { "\($0.name), \($0.club), age \($0.age), overall \($0.ovr)" })
            + chase(career, "To chase", broken: false) + chase(career, "Records broken", broken: true)
            + ["Trophies"] + (grid.isEmpty ? ["Nothing won yet"] : grid)
            + ["Your game", "When you peak"] + career.attributes.map { "\($0.label): \\d+" + ($0.parts.isEmpty ? "" : ", collapsed") }
            + ["All time", "Club", "Country"] + (largestText ? tiles.map { "\($0), [\\d.,]+" } : [tiles.map { "\($0) [\\d.,]+" }.joined(separator: ", ")])
            + (who.keeper && career.club.since != nil ? ["Clean sheets count from .+"] : []) + ["Full club stats", "Trophy cabinet", "Money and life", "Club records"] + (career.feats > 0 ? ["Records"] : []) + ["All-time lists", "Contract and transfers", "Matches and head-to-head"] + (career.seasons.count > 1 ? ["Compare seasons"] : [])
        let start = try #require(read.firstIndex { $0.hasPrefix("Test Kid, ") }, "\(read)"), found = Array(read[start...].prefix(expected.count))
        try #require(found.count == expected.count, "\(read)")
        for (item, pattern) in zip(found, expected) { #expect(item.range(of: "^(\(pattern))$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        let bar = ["Career", "Your player and settings"]
        for item in read[..<start] + read[(start + expected.count)...] where !bar.contains(item) { Issue.record("one item too many: \(item)") }
    }

    /// Before the U18s, in the first season with them, injured, and with no club, trophies or caps.
    @Test(arguments: [false, true]) func readsTheOddMoments(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = try await engine(), real = try #require(try await engine.view("career") as CareerData?)
        var child = real, first = real, hurt = real
        child.seasons = real.seasons.filter { $0.ovr == nil }
        child.rivals = []   // the game gives him none before the first team
        var read = try await reading(engine, child, largestText: largestText)
        #expect(read.contains("No overall yet, You get one with the U18s, at 15."), "\(read)")
        #expect(!read.contains { $0.contains(", overall ") }, "a child has no line")
        child.seasons = []
        #expect(try await reading(engine, child, largestText: largestText).contains("Contract and transfers"))

        first.seasons = Array(real.seasons.filter { $0.ovr != nil }.suffix(1))
        let only = try #require(first.seasons.first)
        read = try await reading(engine, first, largestText: largestText)
        #expect(read.contains("Overall \(only.ovr ?? 0) in \(only.season), first season. Peak so far \(first.peak)"), "\(read)")
        #expect(read.filter { $0 == "\(only.season), age \(only.age), overall \(only.ovr ?? 0)" }.count == 1)

        hurt.injured = "Injured, 3 matchdays out"
        hurt.trophies = []
        hurt.club.apps = 0
        hurt.contract = .init(until: nil, wage: nil, free: false)
        read = try await reading(engine, hurt, largestText: largestText)
        #expect(read.contains { $0.contains("England, Injured, 3 matchdays out") } && read.contains("Nothing won yet") && read.contains("No club matches yet"), "\(read)")
    }

    /// Every kind of move, and a contract that has run out.
    @Test(arguments: [false, true]) func readsTheMoves(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = try await engine()
        var career = try #require(try await engine.view("career") as CareerData?)
        career.values = []   // the value line has its own test in the game
        career.contract = .init(until: 2036, wage: 85.5, free: true)
        career.moves = [.init(season: "2033/34", from: "Everton", to: "Chelsea", kind: "transfer", fee: "€45M"), .init(season: "2032/33", from: "Arsenal", to: "Everton", kind: "transfer", fee: "Free"),
                        .init(season: "2030/31", from: "Everton", to: "Arsenal", kind: "return", fee: nil), .init(season: "2029/30", from: "Arsenal", to: "Everton", kind: "loan", fee: nil)]
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: ScrollView { VStack(alignment: .leading) { ContractPage(career: career) } }.environment(engine))
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where read.last?.hasSuffix("loan") != true { try await Task.sleep(for: .milliseconds(100)); read = items(window) }
        #expect(read == ["Contract and transfers", "Contract", "Wage, €85.5k a week", "Ran out, 2036, you are a free agent", "Market value, \(career.value)", "Transfers", "2033/34, from Everton to Chelsea, for €45M",
                         "2032/33, from Arsenal to Everton, free transfer", "2030/31, from Everton to Arsenal, back from loan", "2029/30, from Arsenal to Everton, loan"])
    }

    /// The line ends with his last season, and the country says nothing about being picked.
    @Test func aRetiredPlayerKeepsHisLine() async throws {
        try turnAccessibilityOn()
        let engine = try await engine(until: "retire"), before = try #require(try await engine.view("career") as CareerData?)
        let choice = try #require(try await engine.view("pending") as PendingData?)
        await engine.act("acc", try #require(choice.options.first { $0.kind == "retire" }).index)
        #expect(engine.season?.phase == "retired")
        let after = try #require(try await engine.view("career") as CareerData?)
        #expect(after.seasons.map(\.season) == before.seasons.map(\.season) && after.country.status == nil && after.injured == nil)
        #expect(try await reading(engine, largestText: false).contains { $0.hasPrefix("Test Kid, Striker, England, Retired") })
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
        for key in ["ucl", "wc", "euro", "league", "uel", "uecl", "cup", "lcup", "scup", "bdo", "kopa", "gboy", "yashin", "gboot", "potsn", "trophy", "award"] {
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
