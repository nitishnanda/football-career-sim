import Foundation
import SwiftUI
import Testing
import UIKit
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

@MainActor struct SeasonScreenTests {
    @Test func badgesUseTheSameInitialsAsTheWebsite() {
        for (name, letters) in [("Arsenal", "ARS"), ("Nottingham Forest", "NF"), ("Liverpool U18", "LIV"), ("Queens Park Rangers", "QPR"), ("", "?")] {
            #expect(ClubBadge.initials(name) == letters)
        }
    }

    @Test func logosAreOnlyAskedForWhenTheFlagIsOn() {
        #expect(ClubBadge.showLogos, "ShowLogos did not reach Info.plist")
        #expect(ClubBadge.logo(40, show: true)?.absoluteString == "https://media.api-sports.io/football/teams/40.png")
        #expect(ClubBadge.logo(40, show: false) == nil)
        #expect(ClubBadge.logo(nil, show: true) == nil)
    }

    @Test func theTableShowsThreePlacesWithThePlayersClubInThem() {
        for (mine, first) in [(1, 1), (2, 1), (3, 2), (12, 11), (19, 18), (20, 18)] {
            let table = (1...20).map { SeasonData.Place(pos: $0, club: "Club \($0)", p: 0, gd: 0, pts: 0, me: $0 == mine) }
            #expect(SeasonData.near(table).map(\.pos) == Array(first..<first + 3), "place \(mine)")
        }
    }
}

/// What VoiceOver stops at on the Season screen, in its order. The UI tests cannot tell: they also see the parts inside an item.
@MainActor struct VoiceOverTests {
    private func items(_ object: NSObject) -> [String] {
        if let dots = object as? UIPageControl { return [dots.accessibilityValue ?? ""] }   // the system's page dots say "page 1 of 7" and have no label
        if object.isAccessibilityElement { return [object.accessibilityLabel ?? ""] }
        if object.accessibilityElementsHidden || (object as? UIView)?.isHidden == true { return [] }
        if let inside = object.accessibilityElements { return inside.compactMap { $0 as? NSObject }.flatMap(items) }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 { return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(items) }
        return (object as? UIView)?.subviews.flatMap(items) ?? []
    }

    /// SwiftUI only describes its views once something like VoiceOver is on.
    func turnAccessibilityOn() throws {
        let path = "/usr/lib/libAccessibility.dylib", root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
        let library = try #require(dlopen(root + path, RTLD_NOW) ?? dlopen(path, RTLD_NOW))
        let set = try #require(dlsym(library, "_AXSSetAutomationEnabled"))
        unsafeBitCast(set, to: (@convention(c) (Int32) -> Void).self)(1)
    }

    private func find(_ object: NSObject, _ label: String) -> NSObject? {
        if object.isAccessibilityElement { return object.accessibilityLabel == label ? object : nil }
        if object.accessibilityElementsHidden || (object as? UIView)?.isHidden == true { return nil }
        var inside = object.accessibilityElements?.compactMap { $0 as? NSObject } ?? []
        if object.accessibilityElements == nil {
            let count = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 { inside = (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject } }
            else { inside = (object as? UIView)?.subviews ?? [] }
        }
        return inside.lazy.compactMap { find($0, label) }.first
    }

    /// The season review as VoiceOver goes through it: each page read, "Next" pressed, and on the offers every "Details and other options" opened.
    func readingTheReview(_ view: some View, largestText: Bool, choice: PendingData) async throws -> (pages: [String], offers: [String]) {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        func wait(_ done: ([String]) -> Bool) async throws -> [String] {
            var read = items(window)
            for _ in 0..<50 where !done(read) { try await Task.sleep(for: .milliseconds(100)); read = items(window) }
            return read
        }
        var pages = try await wait { $0.contains(choice.title) && $0.contains("Next") }
        for _ in 0..<10 {
            guard let next = find(window, "Next") else { break }
            #expect(next.accessibilityActivate(), "Next does nothing")
            try await Task.sleep(for: .seconds(1))
            pages += items(window)
        }
        var offers = try await wait { $0.contains(choice.text) && !$0.contains("Next") }
        for offer in choice.options {
            let label = "Details and other options: " + offer.title
            guard offers.contains(label), let more = find(window, label) else { continue }
            #expect(more.accessibilityActivate(), "\(label) does not open")
            try await Task.sleep(for: .milliseconds(700))
            offers = items(window)
        }
        return (pages, offers)
    }

    /// Puts a screen in a window of its own and lists what VoiceOver stops at, once all the texts given are there. The bars can come later than the rest.
    func reading(_ view: some View, largestText: Bool, until texts: [String]) async throws -> [String] {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = largestText ? .accessibilityExtraExtraExtraLarge : .large
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        defer { window.isHidden = true }
        var read: [String] = []
        for _ in 0..<100 where !texts.allSatisfy({ text in read.contains { $0.contains(text) } }) {
            try await Task.sleep(for: .milliseconds(100))
            read = items(window)
        }
        return read
    }

    /// The page of a career that is over, which takes the place of the season.
    @Test(arguments: [false, true]) func readsTheRetirement(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        await engine.playDemo(until: "retire")
        let choice = try #require(try await engine.view("pending") as PendingData?)
        await engine.act("acc", choice.options.first { $0.kind == "retire" }?.index)
        let legacy = try #require(engine.season?.legacy), read = try await reading(SeasonView().environment(engine), largestText: largestText, until: ["New career"])
        for item in read { print("VOICEOVER retired \(largestText ? "largest" : "usual"): \(item)") }
        #expect(!read.contains(""), "something has no name")
        let numbers = largestText ? legacy.stats.map { "\($0.label), \($0.value)" } : [legacy.stats.map { "\($0.label) \($0.value)" }.joined(separator: ", ")]
        let first = ["Test Kid, \(legacy.tier). Legacy score \(legacy.score)"] + [legacy.next].compactMap(\.self) + numbers + legacy.facts.map { "\($0.label), \($0.value)" }
        #expect(Array(read.drop { $0 != first[0] }.prefix(first.count)) == first)
        #expect(read.contains("Trophies"))   // below the chart and the clubs, which arrive a moment later
        #expect(!read.contains("This season") && !read.contains { $0.hasPrefix("Play next match") })
    }

    /// The sheets: the title, then each choice as one item, and buttons that say which offer they belong to.
    @Test(arguments: ["academy", "training", "offers", "ask", "reinvention", "create"], [false, true]) func readsTheSheets(what: String, largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        var read: [String]
        if what == "create" {
            read = try await reading(CreateSheet().environment(engine), largestText: largestText, until: ["Era", "Height", "Start career"])
            for item in ["Create your player", "Name", "Nationality", "Position", "Foot", "Height", "Build", "Start career"] { #expect(read.contains(item), "\(item) is missing from \(read)") }
            #expect(read.contains { $0.hasPrefix("Surprise me, A hidden style") })
        } else if what == "academy" || what == "training" {
            await engine.playDemo(until: what)
            let choice = try #require(try await engine.view("pending") as PendingData?)
            let last = what == "academy" ? choice.options.last!.title : "Physical"
            read = try await reading(DecisionSheet().environment(engine), largestText: largestText, until: [last, "Decide later"])
            #expect(read.contains(choice.title))
            #expect(read.contains(choice.text))
            #expect(read.contains("Decide later"))
            if what == "academy" { for option in choice.options { #expect(read.contains("\(option.title), \(option.text)")) } }
            for stat in choice.stats ?? [] { #expect(read.contains("\(stat.label), \(stat.value)")) }
        } else {
            await engine.playDemo(until: what)
            let choice = try #require(try await engine.view("pending") as PendingData?)
            let (pages, offers) = try await readingTheReview(DecisionSheet().environment(engine), largestText: largestText, choice: choice)
            read = pages + offers
            #expect(pages.contains(choice.title))
            #expect(pages.contains("Decide later") && offers.contains("Decide later"))
            #expect(offers.contains("What next") && offers.contains(choice.text))
            // the season's numbers, on its first page
            for stat in choice.stats ?? [] { let label = stat.label == "Rating" ? "Average rating" : stat.label; #expect(pages.contains { $0 == "\(label), \(stat.value)" || $0.hasPrefix("\(label), \(stat.value), ") }, "\(label) \(stat.value)") }
            for offer in choice.options {
                let item = [offer.title, offer.league, offer.text].compactMap(\.self).joined(separator: ", ")
                #expect(offers.filter { $0 == item }.count == 1, "\(offer.title) is not one item")
                if offer.canAccept == true { #expect(offers.contains((offer.kind == "retire" ? "Retire: " : "Accept: ") + offer.title)) }
                #expect(offers.contains("Reject · free: " + offer.title) == (offer.canReject == true))
                #expect(offers.contains("Push the bid · 1 decision: " + offer.title) == (offer.canPush == true))
                #expect(offers.contains("Ask to leave · 1 decision: " + offer.title) == (offer.canAsk == true))
                #expect(offers.contains("Counter on wages · 1 decision: " + offer.title) == (offer.canCounter == true))
            }
        }
        for item in read { print("VOICEOVER \(what) \(largestText ? "largest" : "usual"): \(item)") }
        #expect(!read.contains(""), "something has no name")
    }

    @Test(arguments: [false, true]) func readsEachRowAsOneItem(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = Engine(store: SaveStore(folder: folder()))
        await engine.boot()
        await engine.playDemo()
        let read = try await reading(SeasonView().environment(engine), largestText: largestText, until: ["Since August", "Recent matches", "Around the leagues"])
        for item in read { print("VOICEOVER \(largestText ? "largest" : "usual"): \(item)") }
        let season = try #require(engine.season), compare = try #require(season.compare), ratings = season.recent.prefix(10)
        let match = "(Won|Drew|Lost) \\d+ to \\d+ against .+\\. (Your rating [\\d.]+|No rating)"
        let place = "Number \\d+, .+, \\d+ points, played \\d+, goal difference [+-]?\\d+(\\. Your club)?"
        let progress = try #require(try await engine.view("progress") as SeasonData.Progress?)
        let spans = [("Last month", progress.month), ("Since August", progress.season)].flatMap { title, span in
            ["\(title).*"] + Array(repeating: ".+, \\d+ to \\d+ \\([+-]\\d+\\)", count: min(span.rows.count, 4)) + (span.rows.count > 4 ? ["Show all \\d+ changes, .+"] : [])
        }
        let training = (progress.note == nil ? [] : [".+"]) + spans
        let expected = ["20\\d\\d/\\d\\d · Matchday \\d+ of 38", "Test Kid, overall \\d+, Age \\d+, ST, .+, (Starter|Rotation|Squad player), .+ this season(, (Injured, .+ out|Suspended))?", "Play next match: .+", "Skip ahead", "Sim 3 matches", "Sim 10 matches", "Last match, .+\\. You .+\\. Match report"]
            + (season.check == nil ? [] : ["Training check-in", "You have .+", "You are training .+", "Training focus"])
            + (season.mail.isEmpty ? [] : ["Messages"] + Array(repeating: ".+, (Club|National team|Medical staff|Your agent)", count: season.mail.count))
            + ["Your last \\d+ ratings"] + Array(repeating: ".+, (your rating [\\d.]+|no rating)", count: ratings.count)
            + ["This season", "\\d+ games?, \\d+ minutes(, average rating [\\d.]+)?"] + Array(repeating: ".+, \\d+ in total, [\\d.]+ per 90 minutes(\\. .+, [\\d.]+ per 90 minutes)?(\\. .+ (is|are) better)?", count: compare.rows.count)
            + ["Premier League"] + Array(repeating: place, count: 3) + ["Training", "Fitness, .+", "Training focus"] + training + ["Shot map", "All", "Box", "Outside", "Headers", "Drawing of your shots"]
            + (largestText ? ["Shots, \\d+", "Goals, \\d+", "xG, [\\d.]+", "Scored, [\\d.]+%"] : ["Shots \\d+, Goals \\d+, xG [\\d.]+, Scored [\\d.]+%"])
            + ["Heat map", "Heat map of your touches this season", "Recent matches"]
            + Array(repeating: match, count: 4) + ["Show the last \\d+"]
            + (season.buzz.isEmpty ? [] : ["About you"] + Array(repeating: "\\S.+\\. 20\\d\\d/\\d\\d(, Week \\d+)?\\. .+: .+", count: min(season.buzz.count, 2)) + (season.buzz.count > 2 ? ["Show the last \\d+"] : []))
            + ["Around the leagues"] + Array(repeating: "\\S.+\\. 20\\d\\d/\\d\\d(, Week \\d+)?", count: 5) + ["Show the last \\d+"]
        let start = try #require(read.firstIndex { $0.contains("Matchday") && $0.hasPrefix("20") }, "\(read)")
        let found = Array(read[start...].prefix(expected.count))
        try #require(found.count == expected.count, "\(read)")
        for (item, pattern) in zip(found, expected) { #expect(item.range(of: "^(\(pattern))$", options: .regularExpression) != nil, "\(item) is not \(pattern)") }
        let bar = ["Season", engine.season.map { largestText ? "Inbox, \($0.unread) unread" : "Inbox" }, engine.season.map { "\($0.unread)" }, "Your player and settings"]   // the badge on the inbox is read by itself when the bar is up   // the navigation bar, which comes before or after the rest
        for item in read[..<start] + read[(start + expected.count)...] where !bar.contains(item) { Issue.record("one item too many: \(item)") }
    }
}

/// When the career is saved. In the last three the usual waiting time is far too long to matter, so only the rule being tested can save.
@MainActor struct SaveTimingTests {
    private func opened(_ store: SaveStore, patient: Bool = false) async -> Engine {
        let engine = patient ? Engine(store: store, pause: .seconds(600), longest: .seconds(600)) : Engine(store: store)
        await engine.boot()
        return engine
    }

    private func saves(_ store: SaveStore, reach count: Int, within seconds: Double) async throws -> Bool {
        let end = ContinuousClock.now + .seconds(seconds)
        while await store.writes < count {
            guard ContinuousClock.now < end else { return false }
            try await Task.sleep(for: .milliseconds(50))
        }
        return true
    }

    private func age(_ store: SaveStore) async -> Int? { await opened(store).season?.player.age }

    @Test func quickTapsShareOneSaveAfterAPause() async throws {
        let store = SaveStore(folder: folder()), engine = await opened(store)
        await engine.start(Engine.demoPlayer)
        for _ in 0..<3 { await engine.act("yr") }
        #expect(await store.writes == 0, "a save got in the way of the next tap")
        let last = ContinuousClock.now
        #expect(try await saves(store, reach: 1, within: 20))
        #expect(ContinuousClock.now - last > .seconds(1.3))
        try await Task.sleep(for: .seconds(2))
        #expect(await store.writes == 1)
        #expect(await age(store) == 10)
    }

    @Test func nonStopPlayingStillSavesAfterTenSeconds() async throws {
        let store = SaveStore(folder: folder()), engine = await opened(store)
        let begin = ContinuousClock.now
        await engine.start(Engine.demoPlayer)
        while await store.writes == 0, ContinuousClock.now - begin < .seconds(25) {
            await engine.act("cont")   // never a pause of a second and a half
            try await Task.sleep(for: .milliseconds(200))
        }
        #expect(await store.writes == 1)
        #expect(ContinuousClock.now - begin > .seconds(9.5))
    }

    @Test func theEndOfASeasonIsSavedStraightAway() async throws {
        let store = SaveStore(folder: folder()), engine = await opened(store, patient: true)
        await engine.playDemo()
        await engine.settle()
        let before = await store.writes
        await engine.act("next")
        try await Task.sleep(for: .seconds(1))
        #expect(await store.writes == before, "an ordinary match should wait")
        await engine.playSeason()
        #expect(engine.season?.pending == "offers")
        #expect(try await saves(store, reach: before + 1, within: 20))
        #expect(await opened(store).season?.pending == "offers")
    }

    @Test func goingToTheBackgroundSavesStraightAway() async throws {
        let store = SaveStore(folder: folder()), engine = await opened(store, patient: true)
        await engine.start(Engine.demoPlayer)
        await engine.act("yr")
        #expect(await store.writes == 0)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        #expect(try await saves(store, reach: 1, within: 20))
        #expect(await age(store) == 8)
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

    /// What the taps you feel follow: one for a match, one for a run of them, and none for opening the app or anything else.
    @Test func finishedMatchesAreCountedOnce() async throws {
        let place = folder(), engine = Engine(store: SaveStore(folder: place))
        await engine.boot()
        await engine.playDemo()
        #expect(engine.finished == .init(), "a tap for opening the app")
        var shone = Set<Bool>(), count = 0
        for _ in 0..<60 where shone.count < 2 {
            if engine.season?.pending != nil { await engine.act("cont"); #expect(engine.finished.count == count, "a tap for a decision"); continue }
            await engine.act("next")
            count += 1
            let last = try #require(engine.season?.last)
            #expect(engine.finished == .init(count: count, shone: last.goals + last.assists > 0))
            shone.insert(engine.finished.shone)
        }
        #expect(shone.count == 2, "only matches of one kind were played")
        await engine.act("focus", "pas")
        #expect(engine.finished.count == count)
        if engine.season?.pending != nil { await engine.act("cont") }
        await engine.act("blk")
        #expect(engine.finished == .init(count: count + 1, shone: false), "skipping ahead is one light tap")
        await engine.act("cont")
        await engine.playSeason()
        #expect(engine.finished == .init(count: count + 2, shone: false), "a season is one light tap")
        await engine.settle()
        let again = Engine(store: SaveStore(folder: place))
        await again.boot()
        #expect(again.finished == .init())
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

/// Creating a player and answering every kind of decision, through the same calls the sheets make.
@MainActor struct DecisionTests {
    private func opened(_ store: SaveStore = SaveStore(folder: folder())) async -> Engine {
        let engine = Engine(store: store)
        await engine.boot()
        return engine
    }

    private func stopped(at what: String) async throws -> (Engine, PendingData) {
        let engine = await opened()
        await engine.playDemo(until: what)
        return (engine, try #require(try await engine.view("pending") as PendingData?))
    }

    private func pending(_ engine: Engine) async throws -> PendingData? { try await engine.view("pending") }

    /// Creates a player from the engine's own lists, changed by the test, and plays on to the first professional season.
    private func create(_ change: (inout ChoicesData.Player) -> Void) async throws -> (Engine, CareerData) {
        let engine = await opened()
        let choices = try #require(try await engine.view("choices") as ChoicesData?)
        var player = choices.defaults
        change(&player)
        let position = try #require(choices.positions.first { $0.key == player.pos })
        #expect(position.styles.contains { $0.key == player.arch })
        engine.sheet = .create
        await engine.start(player.arguments)
        #expect(engine.sheet == nil)
        #expect(engine.season?.player.age == 7)
        for _ in 0..<12 where engine.season?.phase == "youth" { await engine.act(engine.season?.pending == "academy" ? "sign" : "yr") }
        #expect(engine.season?.pending == "training")
        return (engine, try #require(try await engine.view("career") as CareerData?))
    }

    @Test func aLeftFootedWinger() async throws {
        let (engine, career) = try await create { $0.name = "Lefty"; $0.pos = "W"; $0.side = "L"; $0.foot = "Left"; $0.arch = "Inside Forward"; $0.ht = 174 }
        #expect(engine.season?.player.name == "Lefty")
        #expect(engine.season?.player.pos == "LW")
        #expect(career.style == "Inside Forward")
    }

    @Test func aGoalkeeperTrainsSixGroups() async throws {
        let (engine, career) = try await create { $0.pos = "GK"; $0.arch = "random"; $0.ht = 195 }
        #expect(engine.season?.player.pos == "GK")
        #expect(career.style != nil, "the coaches have not said what his style is")
        let choice = try #require(try await pending(engine))
        #expect(choice.options.count == 6)
        #expect(Set(choice.options.compactMap(\.group)).count == 6)
        await engine.act("focus", choice.options[2].key)
        #expect(try await pending(engine)?.focus == choice.options[2].key)
    }

    @Test func aStartIn2013() async throws {
        let (engine, _) = try await create { $0.startYear = "2013"; $0.tier = "3" }
        #expect(engine.season?.when.hasPrefix("2013/14") == true)
    }

    @Test func anAcademyIsPickedAndJoined() async throws {
        let (engine, choice) = try await stopped(at: "academy")
        #expect(engine.sheet == .decision)
        await engine.act("acad", 1)
        #expect(try await pending(engine)?.selected == 1)
        await engine.act("sign")
        #expect(engine.note == "You joined \(choice.options[1].title).")
        #expect(engine.sheet == nil)
    }

    @Test(arguments: ["push", "ask", "ctr", "rej", "cons"]) func eachOfferActionSaysWhatHappened(action: String) async throws {
        let (engine, before) = try await stopped(at: action == "ask" ? "ask" : "offers")   // his first offers have no club left to ask
        if action == "ask" {
            #expect(engine.season?.player.role != "Youth team")
            let reluctant = try #require(before.options.first { $0.canAsk == true })
            #expect(reluctant.canAccept == false && reluctant.blocked?.contains("must agree to sell") == true, "\(reluctant.title): \(reluctant.stance ?? "")")
        }
        #expect(before.decisionsLeft == 2)
        let allowed: [String: KeyPath<PendingData.Option, Bool?>] = ["push": \.canPush, "ask": \.canAsk, "ctr": \.canCounter, "rej": \.canReject]
        let index = try allowed[action].map { can in try #require(before.options.first { $0[keyPath: can] == true }?.index) }
        await engine.act(action, index)
        #expect(engine.note?.isEmpty == false)
        let after = try #require(try await pending(engine))
        #expect(after.decisionsLeft == (action == "rej" ? 2 : 1))
        if action == "rej" { #expect(!after.options.contains { $0.index == index }) }
        #expect(engine.sheet == .decision)
        await engine.act("focus", "junk")
        #expect(engine.note == nil, "an old note stays")
    }

    @Test func acceptingAMoveOpensTheNextSeason() async throws {
        let (engine, choice) = try await stopped(at: "offers")
        let move = try #require(choice.options.first { $0.kind == "transfer" && $0.canAccept == true })
        await engine.act("acc", move.index)
        #expect(engine.note?.hasPrefix("You joined \(move.club ?? "?").") == true)
        #expect(engine.season?.player.club == move.club)
        #expect(engine.season?.pending == "training")
        #expect(engine.sheet == .promotion && engine.season?.promotion != nil, "his first place in a first team is shown first")
        await engine.act("promo")   // "Let's go" on that screen
        #expect(engine.sheet == .decision, "the sheet goes on to the training choice")
        #expect(try await pending(engine)?.type == "training")
    }

    @Test func retiringEndsTheCareer() async throws {
        let (engine, choice) = try await stopped(at: "retire")
        await engine.act("acc", choice.options.first { $0.kind == "retire" }?.index)
        #expect(engine.season?.phase == "retired")
        #expect(engine.note?.contains("Your legacy") == true)
        #expect(engine.sheet == nil)
        let legacy = try #require(engine.season?.legacy)
        #expect(legacy.stats.map(\.label) == ["Games", "Goals", "Assists"])
        #expect(legacy.facts.map(\.label) == ["Seasons", "Caps", "Peak overall", "Trophies", "Money saved"])
        #expect(legacy.trophies.contains { $0.kind == "trophy" })
    }

    @Test(arguments: ["rein", "reinx"]) func reinvention(action: String) async throws {
        let (engine, choice) = try await stopped(at: "reinvention")
        #expect(choice.reinvention?.options.isEmpty == false)
        await engine.act(action, 0)
        #expect(engine.note?.isEmpty == false)
        #expect(try await pending(engine)?.reinvention == nil)
    }

    /// Swiped away or closed with the app, a decision is still there afterwards, with everything done so far.
    @Test(arguments: ["academy", "training", "offers"]) func aDecisionSurvivesClosingTheApp(what: String) async throws {
        let store = SaveStore(folder: folder()), engine = await opened(store)
        await engine.playDemo(until: what)
        if what == "offers" { await engine.act("cons") }
        if what == "academy" { await engine.act("acad", 2) }
        let before = try #require(try await pending(engine))
        engine.sheet = nil   // swiped away
        #expect(engine.season?.pending == what)
        await engine.act("next")   // playing on is not possible
        #expect(engine.season?.pending == what)
        await engine.settle()

        let again = await opened(store), after = try #require(try await pending(again))
        #expect(again.sheet == .decision)
        #expect(after.title == before.title)
        #expect(after.options.map(\.title) == before.options.map(\.title))
        #expect(after.selected == before.selected)
        #expect(after.decisionsLeft == before.decisionsLeft)
    }
}
