import Observation
import SwiftUI
import WebKit

enum EngineError: LocalizedError {
    case missing, badReply

    var errorDescription: String? {
        switch self {
        case .missing: "The game file is missing from the app."
        case .badReply: "The game sent back something the app could not read."
        }
    }
}

/// Runs the JavaScript engine in a hidden web view and talks to it through GAME (src/56-bridge.js). There is no game logic in Swift.
/// It is a web view and not a JSContext because an app only gets the fast JavaScript compiler inside a web view.
@MainActor @Observable
final class Engine: NSObject {
    enum Status: Equatable { case loading, ready, failed(String) }

    private(set) var status = Status.loading
    /// The Season view, always up to date. Nil when there is no career yet.
    private(set) var season: SeasonData?
    /// Goes up after every change, so the other tabs know to ask for their view again.
    private(set) var revision = 0
    /// True while an action runs. Buttons are disabled so that two cannot overlap.
    private(set) var busy = false
    /// 0 to 1 while a whole season is being played.
    private(set) var progress: Double?
    /// What came of the last action, in the engine's words. Shown until the next one.
    private(set) var note: String?
    /// Set for a moment when the next match is in another competition than the one before.
    var moment: Moment?
    /// The match just played, while it is being told.
    var matchday: MatchData?
    /// The match is on its way to the screen, and what comes after it waits.
    private(set) var telling = false
    /// Debuts, trophies and awards that have just come, while they are on screen.
    var feats: [SeasonData.Feat] = []
    /// An awards night that has just happened, while it is on screen.
    var night: SeasonData.Night?
    /// The last night already there when the career was opened.
    @ObservationIgnored private var hadNight: String?
    /// Those the career already had. Nil until it has been looked at, so that opening a career celebrates nothing.
    @ObservationIgnored private var had: Set<String>?
    @ObservationIgnored private var hurt: String?
    /// The competition of the last next match that was seen.
    @ObservationIgnored private var competition: Moment.Competition?
    /// The full-screen moments, which the screenshot demo and the UI tests leave out unless they ask for them.
    @ObservationIgnored var moments = !Launch.demo || Launch.moments
    /// What the last Sim 3 or Sim 10 played.
    private(set) var sim: Sim?
    /// Goes up once when play, skip or a whole season is done, for the tap that is felt. Shone is a match on its own that I scored or assisted in.
    private(set) var finished = Finished()
    struct Finished: Equatable { var count = 0; var shone = false }
    /// The sheet that is open. A decision opens its own; closing it leaves the decision waiting.
    var sheet: Sheet?
    enum Sheet: String, Identifiable { case create, decision, club, country, promotion, about, slots; var id: Self { self } }
    /// The save slots, as last read, and the one being played.
    private(set) var slots: [SaveStore.Slot] = []
    private(set) var slot = 1
    /// Something to tell the player, shown as an alert.
    var message: String?
    /// Whether the block with the next match is on the screen. The bar above the tab bar says the same, so it makes way.
    var nextShown = false

    /// RootView keeps this in the window at 1x1, or iOS may pause it.
    @ObservationIgnored let webView: WKWebView
    @ObservationIgnored private let store: SaveStore
    @ObservationIgnored private var pageLoad: CheckedContinuation<Void, any Error>?
    @ObservationIgnored private var booting = false

    // Saving takes about a second, and a tap has to wait for it. So it happens once the player pauses, or after a while of non-stop playing
    @ObservationIgnored private let pause: Duration
    @ObservationIgnored private let longest: Duration
    @ObservationIgnored private var changes = 0             // how many there have been
    @ObservationIgnored private var saved = 0               // how many of them are on disk
    @ObservationIgnored private var firstUnsaved: ContinuousClock.Instant?
    @ObservationIgnored private var waiting: Task<Void, Never>?
    @ObservationIgnored private var saving: Task<Void, Never>?

    init(store: SaveStore = SaveStore(), pause: Duration = .seconds(1.5), longest: Duration = .seconds(10)) {
        self.store = store
        self.pause = pause
        self.longest = longest
        let setup = WKWebViewConfiguration()
        setup.websiteDataStore = .nonPersistent()   // saves are files written by SaveStore
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: setup)
        super.init()
        webView.navigationDelegate = self
        webView.isUserInteractionEnabled = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        NotificationCenter.default.addObserver(self, selector: #selector(wentToBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    // MARK: - Talking to GAME

    private static let script = """
        switch (fn) {
          case 'start': return JSON.stringify(GAME.start(args));
          case 'act': return JSON.stringify(GAME.act(args.name, { v: args.v }));
          case 'view': return JSON.stringify(GAME.view(args.name, args.params));
          case 'save': return JSON.stringify(GAME.save());
          case 'load': return JSON.stringify(GAME.load(args.text));
          default: throw new Error('Unknown call: ' + fn);
        }
        """

    /// Values go in as arguments, never pasted into the script, and come back as JSON text.
    func call<T: Decodable>(_ fn: String, _ args: [String: Any] = [:]) async throws -> T {
        let reply = try await webView.callAsyncJavaScript(Self.script, arguments: ["fn": fn, "args": args], in: nil, contentWorld: .page)
        guard let text = reply as? String else { throw EngineError.badReply }
        return try JSONDecoder().decode(T.self, from: Data(text.utf8))
    }

    /// What a screen shows, or nil when there is no career (or, for "pending", nothing to decide).
    func view<T: Decodable>(_ name: String, _ params: [String: Any] = [:]) async throws -> T? {
        try await call("view", ["name": name, "params": params])
    }

    /// One button press in the engine, without refreshing the screens or saving.
    @discardableResult
    func send(_ name: String, _ value: Any? = nil) async throws -> GameState {
        var args: [String: Any] = ["name": name]
        if let value { args["v"] = value }
        return try await call("act", args)
    }

    // MARK: - Starting up

    /// Loads the page, then the newest save the engine accepts. Also used to recover after a crash.
    func boot() async {
        guard !booting else { return }
        booting = true
        defer { booting = false }
        status = .loading
        waiting?.cancel()   // whatever was not saved is gone with the old page
        waiting = nil
        firstUnsaved = nil
        saved = changes
        var problem = ""
        for _ in 0..<3 {
            do {
                try await loadPage()
                slot = await store.slot
                let saves = await store.all()
                var opened = saves.isEmpty
                for text in saves where !opened { opened = try await call("load", ["text": text]) }
                if !opened { message = "Your saved career could not be opened." }
                competition = nil
                had = nil
                hurt = nil
                try await refresh()
                announce()
                status = .ready
                return
            } catch { problem = error.localizedDescription }
        }
        status = .failed(problem)
    }

    private func loadPage() async throws {
        guard let file = Bundle.main.url(forResource: "engine", withExtension: "html") else { throw EngineError.missing }
        let html = try String(contentsOf: file, encoding: .utf8)
        try await withCheckedThrowingContinuation { waiting in
            pageLoad = waiting
            // https, because of a WebKit report that iOS 27 turns the fast compiler off on http pages. Nothing is ever fetched
            webView.loadHTMLString(html, baseURL: URL(string: "https://game.invalid"))
        }
    }

    private func pageLoaded(_ result: Result<Void, any Error>) {
        pageLoad?.resume(with: result)
        pageLoad = nil
    }

    // MARK: - Slots

    func loadSlots() async {
        if let season { await store.name("\(season.player.name) · \(season.player.club) · \(season.seasonLabel)") }
        slot = await store.slot
        slots = await store.list()
    }

    /// Saves this career, then opens the one in another slot. An empty slot waits for a new career.
    func useSlot(_ n: Int) async {
        guard status == .ready, !busy, n != slot else { return }
        await settle()
        guard message == nil else { return }   // the save failed: stay, or what is not on disk is lost
        await loadSlots()
        do { try await store.use(n) } catch { message = "That slot could not be opened."; return }
        slot = n
        sheet = nil
        feats = []
        moment = nil
        matchday = nil
        night = nil
        note = nil
        sim = nil
        await boot()
    }

    func deleteSlot(_ n: Int) async {
        do { try await store.delete(n) } catch { message = "That slot could not be deleted." }
        await loadSlots()
    }

    /// Deletes the saves. Only the demo uses it.
    func forget() async { await store.erase() }

    // MARK: - Actions

    func start(_ player: [String: Any], onStarted: () -> Void = {}) async {
        await work {
            let _: GameState = try await self.call("start", player)
            self.sheet = nil
            self.competition = nil
            self.had = nil
            self.hurt = nil
            try await self.changed()
            onStarted()
        }
    }

    func act(_ name: String, _ value: Any? = nil) async {
        await work {
            let before = self.season?.last?.report
            self.telling = name == "next" && self.moments
            defer { self.telling = false }
            let state = try await self.send(name, value)
            self.note = state.note
            self.sim = state.sim
            try await self.changed()
            guard ["next", "blk", "sim"].contains(name), let last = self.season?.last, last.report != before else { return }
            self.finished = Finished(count: self.finished.count + 1, shone: name == "next" && last.goals + last.assists > 0)
            if name == "next", self.moments { self.matchday = try await self.view("match", ["key": last.report]) }
        }
    }

    /// Marks a message as read, by its id, or "all" of them. It waits for a running action, and leaves the outcome of the last one on the screen.
    func read(_ message: Any) async {
        while busy { try? await Task.sleep(for: .milliseconds(20)) }
        let said = note
        await act("read", message)
        note = said
    }

    /// Shows and saves what a run of send() changed.
    func catchUp() async { await work { try await self.changed() } }

    /// Plays to the end of the season one block at a time, so the screens and the progress bar move along.
    /// It saves once, at the end: a save takes about as long as the whole season does to play.
    func playSeason() async {
        await work {
            let before = self.season?.pending
            let blocks = 5.0   // four reviews, then the run-in
            self.progress = 0
            for done in 1...10 {
                let state = try await self.send("blk")
                self.progress = min(1, Double(done) / blocks)
                try await self.refresh()
                if state.phase != "play" || state.pending != nil || self.season?.promotion != nil { break }
            }
            self.announce()
            self.keep(before)
            self.finished = Finished(count: self.finished.count + 1)
        }
    }

    /// Replaces the career with one from a file: the app's own export, or the file the website downloads.
    func importCareer(_ text: String) async {
        await work {
            let ok: Bool = try await self.call("load", ["text": text])
            if ok { self.competition = nil; self.had = nil; self.hurt = nil; try await self.changed() } else { self.message = "That file is not a career save." }
        }
    }

    func exportCareer() async -> String? { try? await call("save") }

    private func work(_ body: @MainActor () async throws -> Void) async {
        guard status == .ready, !busy else { return }
        busy = true
        note = nil
        sim = nil
        defer { busy = false; progress = nil }
        do { try await body() } catch {
            // after a crash the delegate below brings back the last save. Any other failure may have stopped the engine halfway, so do the same
            guard (error as? WKError)?.code != .webContentProcessTerminated else { return }
            message = "Something went wrong, so the game went back to your last save. (\(error.localizedDescription))"
            await boot()
        }
    }

    private func refresh() async throws {
        let before = season?.pending
        season = try await view("season")
        revision += 1
        let now = season?.pending
        if season?.promotion != nil { sheet = .promotion } else if now != before || sheet == .promotion { sheet = now == nil ? nil : .decision }
    }

    private func changed() async throws {
        let before = season?.pending
        try await refresh()
        announce()
        keep(before)
    }

    /// Looks at the competition of the next match, and says so when it is not the one before. Not while a decision is waiting: it covers what comes after.
    private func announce() {
        if let season {
            let known = had != nil
            let new = season.feats.filter { had?.contains($0.id) == false }
            if moments, !new.isEmpty { feats += new }
            had = Set(season.feats.map(\.id))
            if moments, known, let night = season.night, night.id != hadNight { self.night = night }
            hadNight = season.night?.id
            // the injury screen: when he gets hurt, when the date he is due back moves, and when he is fit again. Out of season it waits
            if season.phase == "play" {
                if moments, known {
                    // only the latest word on his fitness: a date that moved, or a return, replaces what has not been read yet
                    let news = season.injury.map { $0.id == hurt ? [] : [$0] } ?? (hurt == nil ? [] : [.fit])
                    if !news.isEmpty { feats = feats.filter { $0.kind != "injury" && $0.kind != "fit" } + news }
                }
                hurt = season.injury?.id
            }
        }
        guard let season, season.pending == nil, season.promotion == nil, let next = season.next, let now = Moment.Competition(next) else { return }
        if moments, let competition, competition != now { moment = Moment(next: next, to: now, from: competition, club: season.player) }
        competition = now
    }

    // MARK: - Saving

    /// Saves soon, or straight away when a season has just ended (the offers have just arrived).
    private func keep(_ before: String?) {
        saveSoon()
        if season?.pending == "offers", before != "offers" { Task { await saveNow() } }
    }

    private func saveSoon() {
        changes += 1
        let now = ContinuousClock.now, first = firstUnsaved ?? now
        firstUnsaved = first
        waiting?.cancel()
        waiting = Task {
            try? await Task.sleep(until: min(now + pause, first + longest), clock: .continuous)
            guard !Task.isCancelled else { return }
            waiting = nil
            await saveNow()
        }
    }

    /// Returns once everything up to this moment is on disk. Later changes wait for their own turn.
    private func saveNow() async {
        waiting?.cancel()
        waiting = nil
        let target = changes
        while saved < target {
            if let saving { await saving.value; continue }
            saving = Task {
                await write()
                saving = nil
            }
        }
    }

    private func write() async {
        let covers = changes
        firstUnsaved = nil
        do {
            if let text: String = try await call("save") { try await store.write(text) }
        } catch {
            if (error as? WKError)?.code != .webContentProcessTerminated { message = "Your career could not be saved. (\(error.localizedDescription))" }
        }
        saved = max(saved, covers)   // after a failure too: the player has been told, and the next change tries again
    }

    /// Lets a running action finish, then saves everything.
    func settle() async {
        while busy { try? await Task.sleep(for: .milliseconds(20)) }
        await saveNow()
    }

    /// iOS may end the app at any time after this, so nothing can be left waiting.
    @objc private func wentToBackground() {
        let time = UIApplication.shared.beginBackgroundTask()
        Task {
            await settle()
            UIApplication.shared.endBackgroundTask(time)
        }
    }
}

extension Engine: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { pageLoaded(.success(())) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) { pageLoaded(.failure(error)) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { pageLoaded(.failure(error)) }

    /// iOS can end the web view's process at any time, for example when memory is short.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if pageLoad != nil { return pageLoaded(.failure(WKError(.webContentProcessTerminated))) }   // boot() tries again
        Task { await boot() }
    }
}

/// Puts the engine's web view in the window.
struct EngineHost: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}
