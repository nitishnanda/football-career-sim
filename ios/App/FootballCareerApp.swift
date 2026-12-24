import SwiftUI

@main
struct FootballCareerApp: App {
    @State private var engine = Engine(store: Launch.demo ? SaveStore(folder: .temporaryDirectory.appending(path: "Demo")) : SaveStore())
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
                .task {
                    await engine.boot()
                    if Launch.demo { await engine.playDemo(); print("DEMO READY"); fflush(stdout) }   // the CI script waits for this line
                    if Launch.bench { await engine.bench() }
                }
        }
        .onChange(of: phase) { _, now in
            guard now == .background else { return }
            // actions save as they go, so this only waits for one that is still running or being written
            let time = UIApplication.shared.beginBackgroundTask()
            Task {
                await engine.settle()
                UIApplication.shared.endBackgroundTask(time)
            }
        }
    }
}

/// Launch options for screenshots and tests: -demo (a ready-made career that leaves the real one alone), -tab <name>, -query <text>
/// and -bench (with -demo: time some seasons, print the result and quit).
enum Launch {
    private static let args = ProcessInfo.processInfo.arguments
    private static func value(_ name: String) -> String? {
        args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
    }

    static let demo = args.contains("-demo")
    static let bench = args.contains("-bench")
    static let tab = value("-tab").flatMap(AppTab.init(rawValue:)) ?? .season
    static let query = value("-query") ?? ""
}

extension Engine {
    static let demoPlayer: [String: Any] = ["name": "Test Kid", "nat": "England", "pos": "ST", "side": "R", "arch": "Poacher", "foot": "Right",
                                            "ht": 182, "frame": "Athletic", "tier": 3]

    /// The same career every time: from childhood to the first review of his first season in the first team.
    func playDemo() async {
        var player = Self.demoPlayer
        player["seed"] = "demo"
        await start(player)
        do {
            for _ in 0..<80 {
                guard let now: SeasonData = try await view("season") else { return }
                if now.pending != nil { try await answer() }
                else if now.phase == "youth" { try await send("yr") }
                else if now.player.role == "Youth team" { try await send("ssn") }
                else { try await send("blk"); break }
            }
        } catch { message = error.localizedDescription }
        await act("cont")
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
