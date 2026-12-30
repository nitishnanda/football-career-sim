import SwiftUI

@main
struct FootballCareerApp: App {
    /// The navigation titles in the headline face, like every other title.
    init() {
        // shortcut: read once, so after a change of look the titles follow at the next launch
        guard UserDefaults.standard.string(forKey: "look") != Look.clean.rawValue else { return }
        let bar = UINavigationBar.appearance()
        func face(_ size: CGFloat, _ style: UIFont.TextStyle) -> [NSAttributedString.Key: Any] { [.font: UIFontMetrics(forTextStyle: style).scaledFont(for: .systemFont(ofSize: size, weight: .black, width: .compressed))] }
        bar.largeTitleTextAttributes = face(42, .largeTitle)
        bar.titleTextAttributes = face(22, .headline)
    }

    @State private var engine = Engine(store: Launch.demo ? SaveStore(folder: .temporaryDirectory.appending(path: "Demo")) : SaveStore())

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
                .task {
                    if Launch.demo, Launch.career != "saved" { await engine.forget() }   // or the last demo's sheet shows until the new one starts
                    await engine.boot()
                    if Launch.demo, Launch.career == nil { await engine.playDemo(); print("DEMO READY"); fflush(stdout) }   // the CI script waits for this line
                    if Launch.bench { await engine.bench() }
                }
        }
    }
}

/// Launch options for screenshots and tests: -demo (a ready-made career that leaves the real one alone), -tab <name>, -query <text>
/// -keeper (with -demo: a goalkeeper instead of a striker), -until <decision> (with -demo: stop at the first academy, training, offers, retire, reinvention, promotion or check-in, or u18 for the middle of his first season in the U18s, awards for the first Ballon d'Or night of his first-team career, question for the first time someone asks him something), -career none or saved (with -demo:
/// start with nothing, or with what the last demo left), -year <start> (with -demo: the season the career starts in) -nat <country> (with -demo: play for that country) -bench (with -demo: time some seasons, print the result and quit) and -moments (with -demo: show the full-screen moments).
enum Launch {
    private static let args = ProcessInfo.processInfo.arguments
    private static func value(_ name: String) -> String? {
        args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
    }

    static let demo = args.contains("-demo")
    static let bench = args.contains("-bench")
    static let moments = args.contains("-moments")
    static let keeper = args.contains("-keeper")
    static let tab = value("-tab").flatMap(AppTab.init(rawValue:)) ?? .season
    static let query = value("-query") ?? ""
    static let until = value("-until")
    static let year = value("-year").flatMap(Int.init)
    static let nat = value("-nat")
    static let career = demo ? value("-career") : nil   // never touches the real career
}

extension Engine {
    static let demoPlayer: [String: Any] = ["name": "Test Kid", "nat": "England", "pos": "ST", "side": "R", "arch": "Poacher", "foot": "Right",
                                            "ht": 182, "frame": "Athletic", "tier": 3]

    /// The same career every time: from childhood to the first check-in of his first season in the first team, or to the first decision of the kind asked for.
    func playDemo(until: String? = Launch.until, keeper: Bool = Launch.keeper) async {
        var player = Self.demoPlayer
        if keeper { player.merge(["pos": "GK", "arch": "random"]) { $1 } }
        player["seed"] = "demo"
        if let year = Launch.year { player["startYear"] = year }
        if let nat = Launch.nat { player["nat"] = nat }
        await start(player)
        do {
            for _ in 0..<400 {
                guard let now: SeasonData = try await view("season") else { return }
                if now.promotion != nil { if until == "promotion" { return await catchUp() }; try await send("promo") }
                if until == "check-in", now.check != nil, now.player.role != "Youth team" { return await catchUp() }
                if until == "u18", now.check != nil { return await catchUp() }
                if until == "awards", let night = now.night, night.ballonDor != nil { await catchUp(); self.night = night; return }
                if until == "question", now.ask != nil { return await catchUp() }
                if let until, now.pending != nil, let choice: PendingData = try await view("pending"), choice.matches(until) { return await catchUp() }
                if now.pending != nil { try await answer() }
                else if now.phase == "youth" { try await send("yr") }
                else if ["promotion", "check-in", "u18", "question"].contains(until) { try await send("blk") }
                else if until == "awards", now.player.role != "Youth team" { try await send("blk") }
                else if now.player.role == "Youth team" || until != nil || now.player.age < 19 { try await send("ssn") }   // 19: old enough to have heard from his country
                else { try await send("blk"); if until == nil { break } }
            }
        } catch { message = error.localizedDescription }
        await act("cont")
        await act("focus", "fin")
    }

    /// Takes the plainest choice for whatever is waiting: the first academy, no change in training, stay at the club.
    private func answer() async throws {
        guard let choice: PendingData = try await view("pending") else { return }
        switch choice.type {
        case "academy": try await send("sign")
        case "offers":
            let open = choice.options.filter { $0.canAccept == true }
            try await send("acc", (open.first { ["stay", "keep", "return"].contains($0.kind ?? "") } ?? open.first)?.index)
        default: try await send("cont")
        }
    }

    /// Prints how long a season takes: the engine alone in one go, then the way the app plays it, then the save after it. Also one match.
    func bench() async {
        let clock = ContinuousClock()
        func toKickOff() async throws {
            for _ in 0..<5 {   // the offers, then the training choice that opens the season
                guard let choice: PendingData = try await view("pending") else { return }
                try await answer()
                if choice.type == "training" { return }
            }
            throw EngineError.badReply
        }
        func seconds(_ time: Duration) -> String { (time / .seconds(1)).formatted(.number.precision(.fractionLength(2))) }
        do {
            try await send("ssn")   // finish the demo's season first
            for run in 1...4 {
                try await toKickOff()
                let engineOnly = try await clock.measure { try await send("ssn") }
                try await toKickOff()
                await act("next")
                await settle()
                let match = await clock.measure { await act("next") }
                await settle()
                let inApp = await clock.measure { await playSeason() }
                let save = await clock.measure { await settle() }
                print("SEASON \(run): engine only \(seconds(engineOnly)) s, in the app \(seconds(inApp)) s, then saving \(seconds(save)) s. One match \(seconds(match)) s")
            }
        } catch { print("SEASON failed: \(error)") }
        exit(0)
    }
}

private extension PendingData {
    /// The decisions -until can stop at. "offers" waits for a summer with a club that wants him.
    func matches(_ what: String) -> Bool {
        switch what {
        case "offers": type == what && options.contains { $0.canPush == true }
        case "retire": options.contains { $0.kind == what }
        case "reinvention": reinvention != nil
        case "ask": options.contains { $0.canAsk == true }   // a summer when his club does not want to sell
        default: type == what
        }
    }
}
