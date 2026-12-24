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
    /// Something to tell the player, shown as an alert.
    var message: String?

    /// RootView keeps this in the window at 1x1, or iOS may pause it.
    @ObservationIgnored let webView: WKWebView
    @ObservationIgnored private let store: SaveStore
    @ObservationIgnored private var pageLoad: CheckedContinuation<Void, any Error>?
    @ObservationIgnored private var booting = false
    @ObservationIgnored private var unsaved = false
    @ObservationIgnored private var saving: Task<Void, Never>?

    init(store: SaveStore = SaveStore()) {
        self.store = store
        let setup = WKWebViewConfiguration()
        setup.websiteDataStore = .nonPersistent()   // saves are files written by SaveStore
        webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: setup)
        super.init()
        webView.navigationDelegate = self
        webView.isUserInteractionEnabled = false
        #if DEBUG
        webView.isInspectable = true
        #endif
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
        var problem = ""
        for _ in 0..<3 {
            do {
                try await loadPage()
                let saves = await store.all()
                var opened = saves.isEmpty
                for text in saves where !opened { opened = try await call("load", ["text": text]) }
                if !opened { message = "Your saved career could not be opened." }
                try await refresh()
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

    // MARK: - Actions

    func start(_ player: [String: Any]) async {
        await work {
            let _: GameState = try await self.call("start", player)
            try await self.changed()
        }
    }

    func act(_ name: String, _ value: Any? = nil) async {
        await work {
            try await self.send(name, value)
            try await self.changed()
        }
    }

    /// Joins an academy: pick it, then sign.
    func join(_ index: Int) async {
        await work {
            try await self.send("acad", index)
            try await self.send("sign")
            try await self.changed()
        }
    }

    /// Plays to the end of the season one block at a time, so the screens and the progress bar move along.
    /// It saves once, at the end: a save takes about as long as the whole season does to play.
    func playSeason() async {
        await work {
            let blocks = 5.0   // four reviews, then the run-in
            self.progress = 0
            for done in 1...10 {
                let review = try await self.send("blk").pending == "review"
                if review { try await self.send("cont") }
                self.progress = min(1, Double(done) / blocks)
                try await self.refresh()
                if !review { break }
            }
            self.saveSoon()
        }
    }

    /// Replaces the career with one from a file: the app's own export, or the file the website downloads.
    func importCareer(_ text: String) async {
        await work {
            let ok: Bool = try await self.call("load", ["text": text])
            if ok { try await self.changed() } else { self.message = "That file is not a career save." }
        }
    }

    func exportCareer() async -> String? { try? await call("save") }

    private func work(_ body: @MainActor () async throws -> Void) async {
        guard status == .ready, !busy else { return }
        busy = true
        defer { busy = false; progress = nil }
        do { try await body() } catch {
            // after a crash the delegate below brings back the last save. Any other failure may have stopped the engine halfway, so do the same
            guard (error as? WKError)?.code != .webContentProcessTerminated else { return }
            message = "Something went wrong, so the game went back to your last save. (\(error.localizedDescription))"
            await boot()
        }
    }

    private func refresh() async throws {
        season = try await view("season")
        revision += 1
    }

    private func changed() async throws {
        try await refresh()
        saveSoon()
    }

    // MARK: - Saving

    /// Saves in the background. Changes that arrive during a save are covered by one more save after it.
    private func saveSoon() {
        unsaved = true
        guard saving == nil else { return }
        saving = Task {
            while unsaved {
                unsaved = false
                do {
                    if let text: String = try await call("save") { try await store.write(text) }
                } catch {
                    if (error as? WKError)?.code != .webContentProcessTerminated { message = "Your career could not be saved. (\(error.localizedDescription))" }
                }
            }
            saving = nil
        }
    }

    /// Waits until everything that has happened is on disk.
    func settle() async {
        while busy || saving != nil { try? await Task.sleep(for: .milliseconds(20)) }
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
