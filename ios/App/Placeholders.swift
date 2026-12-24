import SwiftUI
import UniformTypeIdentifiers

// Stand-ins for the real screens, which are Tasks 3 to 8 in docs/plan/PLAN.md. Each one shows live data from its GAME view.

/// The frame every tab shares: title, menu, and what to show before there is a career.
struct Screen<Content: View>: View {
    @Environment(Engine.self) private var engine
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    switch engine.status {
                    case .loading: ProgressView("Getting the game ready").frame(maxWidth: .infinity).padding(.top, 80)
                    case .failed(let why):
                        ContentUnavailableView("The game did not start", systemImage: "exclamationmark.triangle", description: Text(why))
                        ActionButton("Try again") { await engine.boot() }
                    case .ready:
                        if engine.season == nil {
                            Card(title: "No career yet") { Text("Start one here, or bring one over from the website with the menu at the top.") }
                            ActionButton("Start a career") { await engine.start(Engine.demoPlayer) }
                        } else { content }
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            .navigationTitle(title)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { CareerMenu() } }
        }
    }
}

/// Asks for a view again whenever the career changes, or when the parameters do.
struct Loaded<Value: Decodable & Sendable, Content: View>: View {
    @Environment(Engine.self) private var engine
    let name: String
    var params: [String: String] = [:]
    @ViewBuilder let content: (Value) -> Content
    @State private var value: Value?
    @State private var problem: String?

    private struct Key: Equatable { var revision: Int; var params: [String: String] }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let value { content(value) } else if let problem { Text(problem).foregroundStyle(Theme.secondary) }
        }
        .task(id: Key(revision: engine.revision, params: params)) {
            do { value = try await engine.view(name, params); problem = nil } catch { value = nil; problem = "\(error)" }
        }
    }
}

struct ActionButton: View {
    @Environment(Engine.self) private var engine
    let title: String
    let action: @MainActor () async -> Void

    init(_ title: String, action: @escaping @MainActor () async -> Void) { self.title = title; self.action = action }

    var body: some View {
        Button { Task { await action() } } label: {
            Text(title).fontWeight(.semibold).foregroundStyle(Theme.onAccent).frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .disabled(engine.busy)
        .accessibilityIdentifier(title)
    }
}

struct SeasonView: View {
    @Environment(Engine.self) private var engine

    var body: some View {
        Screen(title: "Season") {
            if let season = engine.season {
                if season.pending != nil { Loaded(name: "pending") { (choice: PendingData) in Decision(choice: choice) } }
                Card(title: season.player.name) {
                    Row(label: season.player.club, value: "\(season.player.pos) · Age \(season.player.age)", first: true)
                    Row(label: "Overall", value: "\(season.player.ovr)")
                    Row(label: "Squad role", value: season.player.role)
                    Row(label: "Apps, goals, assists", value: "\(season.stats.apps), \(season.stats.goals), \(season.stats.assists)")
                }
                if let last = season.last {
                    Card(title: "Last match") {
                        Row(label: last.comp, value: "Full time", first: true)
                        Row(label: "\(last.home) v \(last.away)", value: "\(last.hg)–\(last.ag)")
                        Row(label: "Your rating", value: last.rating.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "Did not play")
                    }
                }
                if let progress = engine.progress {
                    ProgressView("Playing the season", value: progress).padding(.horizontal, 4)
                } else if season.phase == "youth", season.pending == nil {
                    ActionButton("Next year") { await engine.act("yr") }
                } else if season.phase == "play", season.pending == nil {
                    ActionButton("Play to the end of the season") { await engine.playSeason() }
                }
                if !season.table.isEmpty {
                    Card(title: "Table") {
                        ForEach(season.table.prefix(5), id: \.pos) { Row(label: "\($0.pos)  \($0.club)", value: "\($0.pts)", strong: $0.me, first: $0.pos == 1) }
                    }
                }
            }
        }
    }
}

/// Whatever the game is waiting for, as plain buttons until Task 4 builds the real sheets.
private struct Decision: View {
    @Environment(Engine.self) private var engine
    let choice: PendingData

    var body: some View {
        Card(title: choice.title) { Text(choice.text) }
        switch choice.type {
        case "academy": options { await engine.join($0) }
        case "offers": options { await engine.act("acc", $0) }
        default: ActionButton("Continue") { await engine.act("cont") }
        }
    }

    private func options(_ pick: @escaping @MainActor (Int) async -> Void) -> some View {
        ForEach(choice.options.filter { $0.canAccept != false }, id: \.index) { option in
            Card { Text(option.title).bold(); Text(option.text).font(.subheadline).foregroundStyle(Theme.secondary) }
            ActionButton(option.title) { await pick(option.index ?? 0) }
        }
    }
}

struct TeamView: View {
    var body: some View {
        Screen(title: "Team") {
            Loaded(name: "team") { (team: TeamData) in
                Card(title: team.club) {
                    Row(label: "Manager", value: team.manager ?? "None", first: true)
                    Row(label: "In your spot", value: team.rival.map { "\($0.name) · \($0.ovr)" } ?? "Nobody")
                }
                if !team.xi.isEmpty {
                    Card(title: "Line-up") {
                        ForEach(Array(team.xi.enumerated()), id: \.offset) { Row(label: "\($1.pos)  \($1.name)", value: "\($1.ovr)", strong: $1.me, first: $0 == 0) }
                    }
                }
            }
        }
    }
}

struct LeagueView: View {
    var body: some View {
        Screen(title: "League") {
            Loaded(name: "league", params: ["tab": "table"]) { (league: LeagueData) in
                Card(title: "Table") {
                    ForEach(league.table, id: \.pos) { Row(label: "\($0.pos)  \($0.club)", value: "\($0.p) · \($0.gd > 0 ? "+" : "")\($0.gd) · \($0.pts)", strong: $0.me, first: $0.pos == 1) }
                }
                Text("Played, goal difference, points. \(league.leagues.count) competitions in the game.").font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct CareerView: View {
    var body: some View {
        Screen(title: "Career") {
            Loaded(name: "career") { (career: CareerData) in
                Card(title: "Overall \(career.ovr)") {
                    Row(label: "Playing style", value: career.style ?? "Not known yet", first: true)
                    Row(label: "Market value", value: career.value)
                    Row(label: "Wage", value: career.contract.wage.map { "€\($0.formatted())k a week" } ?? "None")
                    Row(label: "Runs until", value: career.contract.until.map(String.init) ?? "No contract")
                }
                Card(title: "Attributes") {
                    ForEach(career.attributes, id: \.key) { Row(label: $0.label, value: "\($0.value)", first: $0.key == career.attributes.first?.key) }
                }
                Card(title: "When you peak") {
                    ForEach(career.peaks, id: \.key) { Row(label: $0.label, value: "\($0.from)–\($0.to)", first: $0.key == career.peaks.first?.key) }
                }
            }
        }
    }
}

struct SearchView: View {
    @State private var query = Launch.query

    var body: some View {
        Screen(title: "Search") {
            Loaded(name: "search", params: ["q": query]) { (found: SearchData) in
                if found.clubs.isEmpty && found.players.isEmpty {
                    Text(query.isEmpty ? "Search for a player or a club." : "Nothing found.").foregroundStyle(Theme.secondary)
                }
                if !found.clubs.isEmpty {
                    Card(title: "Clubs") { ForEach(found.clubs, id: \.id) { Row(label: $0.name, value: $0.league, first: $0.id == found.clubs.first?.id) } }
                }
                if !found.players.isEmpty {
                    Card(title: "Players") {
                        ForEach(Array(found.players.enumerated()), id: \.offset) { Row(label: "\($1.pos)  \($1.name)", value: "\($1.club) · \($1.ovr)", first: $0 == 0) }
                    }
                }
            }
        }
        .searchable(text: $query, placement: field, prompt: "Players and clubs")
    }

    /// iOS 26 puts the field at the bottom, in place of the tab bar. iOS 27 puts it under the title and hides it until you pull down, so keep it open there.
    private var field: SearchFieldPlacement {
        if #available(iOS 27, *) { .navigationBarDrawer(displayMode: .always) } else { .automatic }
    }
}

/// Import and export, so a career from the website can be moved over.
struct CareerMenu: View {
    @Environment(Engine.self) private var engine
    @State private var file: CareerFile?
    @State private var exporting = false
    @State private var importing = false
    @State private var confirming = false

    var body: some View {
        Menu("Career file", systemImage: "ellipsis") {
            Button("Import a career", systemImage: "square.and.arrow.down") { if engine.season == nil { importing = true } else { confirming = true } }
            Button("Export this career", systemImage: "square.and.arrow.up") {
                Task { if let text = await engine.exportCareer() { file = CareerFile(text: text); exporting = true } }
            }
            .disabled(engine.season == nil)
        }
        .disabled(engine.status != .ready || engine.busy)
        .alert("Replace your career?", isPresented: $confirming) {
            Button("Choose a file", role: .destructive) { importing = true }
            Button("Cancel", role: .cancel) {}
        } message: { Text("The career you import takes the place of this one. Export this one first if you want to keep it.") }
        .fileExporter(isPresented: $exporting, document: file, contentType: .plainText, defaultFilename: "football-career") { result in
            if case .failure(let error) = result { engine.message = error.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText]) { result in
            do {
                let url = try result.get(), open = url.startAccessingSecurityScopedResource()
                defer { if open { url.stopAccessingSecurityScopedResource() } }
                let text = try String(contentsOf: url, encoding: .utf8)
                Task { await engine.importCareer(text) }
            } catch { engine.message = "That file could not be read." }
        }
    }
}

struct CareerFile: FileDocument {
    static let readableContentTypes = [UTType.plainText]
    var text: String

    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
}
