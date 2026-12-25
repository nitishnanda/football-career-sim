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
        #expect(career.trophies.isEmpty == (until == nil))
        let one = "[\\d.,]+", season = "20\\d\\d/\\d\\d, .+, (1 app|(?!1 )\\d+ apps), (1 goal|(?!1 )\\d+ goals), (1 assist|(?!1 )\\d+ assists), (average rating [\\d.]+|no rating)"
        let country = largestText ? ["Caps, \\d+", "Goals, \\d+", "Assists, \\d+", "Rating, .+"] : ["Caps \\d+, goals \\d+, assists \\d+, (average rating [\\d.]+|no rating yet)"]
        let expected = ["20\\d\\d/\\d\\d · Season \\d+", "Test Kid, overall \\d\\d\\. .+, Age \\d\\d, England", "Attributes"] + career.attributes.map { "\($0.label): \\d+, collapsed" }
            + ["When you peak"] + (largestText && (engine.season?.player.age ?? 0) >= 16 ? ["You, \\d\\d"] : [])
            + career.peaks.map { "\($0.label), best from age \\d\\d to \\d\\d\\. (Still to come|Behind you|You are there now, at \\d\\d)" }
            + ["Contract", "Wage, €\(one)k a week", "Runs until, 20\\d\\d", "Market value, €\(one)[Mk]", "Trophies"]
            + (career.trophies.isEmpty ? ["Nothing won yet"] : career.trophies.map { "\($0.name), won (once|\\d+ times): 20.+" })
            + ["England"] + country + ["Seasons"] + career.seasons.filter { $0.ovr != nil }.map { _ in season } + ["Show childhood seasons"]
        let start = try #require(read.firstIndex { $0.contains(" · Season ") }, "\(read)"), found = Array(read[start...].prefix(expected.count))
        try #require(found.count == expected.count, "\(read)")
        for (item, pattern) in zip(found, expected) { #expect(item.range(of: "^(\(pattern))$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        let bar = ["Career", "Your player and settings"]
        for item in read[..<start] + read[(start + expected.count)...] where !bar.contains(item) { Issue.record("one item too many: \(item)") }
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
