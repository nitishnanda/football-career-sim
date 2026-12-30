import SwiftUI
import UniformTypeIdentifiers

/// The frame every tab shares: title, menu, and what to show before there is a career.
struct Screen<Content: View>: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.look) private var look
    let title: String
    var subtitle: String?
    var titleMode = ToolbarTitleDisplayMode.automatic
    /// How many unread messages matter, on the tab that has the inbox.
    var unread: Int?
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                if let subtitle {
                    Text(subtitle.stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary)
                        .accessibilityElement(children: .ignore).accessibilityLabel(subtitle).accessibilityAddTraits(.isStaticText)   // one line to VoiceOver
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.padding).padding(.bottom, 10)
                }
                VStack(alignment: .leading, spacing: 28) {
                    switch engine.status {
                    case .loading: ProgressView("Getting the game ready").frame(maxWidth: .infinity).padding(.top, 80)
                    case .failed(let why):
                        ContentUnavailableView("The game did not start", systemImage: "exclamationmark.triangle", description: Text(why))
                        ActionButton("Try again") { await engine.boot() }
                    case .ready:
                        if engine.season == nil {
                            Card(title: "No career yet") { Text("Start one here, or bring one over from the website with the menu at the top.") }
                            ActionButton("Create your player") { engine.sheet = .create }
                        } else { content }
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.bottom, 24)
            }
            .background(Theme.background)
            // the tab bar is glass, and over a white or lime block its labels would fade. Black on black cannot be seen.
            // Only as tall as the room the bar takes, or it dims the block above it
            .overlay { if look == .bold { TabBarShade() } }
            .navigationTitle(title)
            .toolbarTitleDisplayMode(titleMode)
            .scrollEdgeEffectStyle(.hard, for: .top)
            .toolbar {
                if let unread {
                    ToolbarItem(placement: .topBarTrailing) { InboxButton(unread: unread, textSize: textSize) }
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                }
                ToolbarItem(placement: .topBarTrailing) { CareerMenu(textSize: textSize) }
            }
            .navigationDestination(for: Page.self) { PageView(page: $0) }
        }
    }
}

private struct TabBarShade: View {
    var body: some View {
        GeometryReader { room in
            LinearGradient(colors: [.clear, .black.opacity(0.85)], startPoint: .top, endPoint: .center)
                .frame(height: room.safeAreaInsets.bottom)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .ignoresSafeArea()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Asks for a view again whenever the career changes, or when the parameters do.
struct Loaded<Value: Decodable & Sendable, Content: View>: View {
    @Environment(Engine.self) private var engine
    let name: String
    var params: [String: String] = [:]
    /// What to say when the game has nothing to show, such as the page of a player who has stopped.
    var missing: String?
    @ViewBuilder let content: (Value) -> Content
    @State private var value: Value?
    @State private var problem: String?
    @Environment(\.accessibilityReduceMotion) private var still

    private struct Key: Equatable { var revision: Int; var params: [String: String] }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let value { content(value) } else if let problem { Text(problem).foregroundStyle(Theme.secondary) }
        }
        .animation(still ? nil : .easeOut(duration: 0.2), value: value == nil)   // the page fades in rather than appearing
        .task(id: Key(revision: engine.revision, params: params)) {
            do { value = try await engine.view(name, params); problem = value == nil ? missing : nil } catch { value = nil; problem = "\(error)" }
        }
    }
}

/// The lime button, or a grey one for the choices that matter less.
struct ActionButton: View {
    @Environment(Engine.self) private var engine
    let title: String
    var quiet = false
    var id: String?
    /// What VoiceOver says when the title alone is not clear, such as one of several Accept buttons.
    var spoken: String?
    let action: @MainActor () async -> Void

    init(_ title: String, quiet: Bool = false, id: String? = nil, spoken: String? = nil, action: @escaping @MainActor () async -> Void) {
        self.title = title; self.quiet = quiet; self.id = id; self.spoken = spoken; self.action = action
    }

    var body: some View {
        Button { Task { await action() } } label: {
            Text(title).font(quiet ? .subheadline.weight(.semibold) : .body.weight(.semibold)).foregroundStyle(quiet ? .white : Theme.onAccent).frame(maxWidth: .infinity, minHeight: 32)
        }
        .buttonStyle(.borderedProminent)
        .tint(quiet ? Theme.fill : Theme.accent)
        .disabled(engine.busy)
        .accessibilityLabel(spoken ?? title)
        .accessibilityInputLabels([title])
        .accessibilityIdentifier(id ?? title)
    }
}

/// The player's initials at the top right: the whole season in one go, and import and export so a career from the website can be moved over.
struct CareerMenu: View {
    @Environment(Engine.self) private var engine
    let textSize: DynamicTypeSize   // from outside the toolbar, which limits it
    @State private var exporting = false
    @State private var importing = false
    @State private var confirming = false
    @State private var replacing = false
    @AppStorage("look") private var look = Look.bold

    var body: some View {
        Menu {
            if engine.season?.phase == "play", engine.season?.pending == nil {
                Button("Play to the end of the season", systemImage: "forward.end") { Task { await engine.playSeason() } }
                Divider()
            }
            Button("New career", systemImage: "plus") { if engine.season == nil { engine.sheet = .create } else { replacing = true } }
            Button("Import career", systemImage: "square.and.arrow.down") { if engine.season == nil { importing = true } else { confirming = true } }
            Button("Export career", systemImage: "square.and.arrow.up") { exporting = true }
            .disabled(engine.season == nil)
            Button("Career slots", systemImage: "square.stack") { engine.sheet = .slots }
            Picker("Look", systemImage: "textformat", selection: $look) { ForEach(Look.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.menu)
            Button("About the data", systemImage: "info.circle") { engine.sheet = .about }
        } label: {
            if let name = engine.season?.player.name {
                Text(String(name.split(separator: " ").prefix(2).compactMap(\.first)).uppercased()).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.3).dynamicTypeSize(textSize)   // grows until the circle is full
                    .frame(width: 32, height: 32).frame(width: 12)   // the system adds 16 on both sides, so this makes its glass a 44 point circle
            } else { Image(systemName: "ellipsis") }
        }
        .accessibilityLabel("Your player and settings")
        .accessibilityShowsLargeContentViewer { Label("Your player and settings", systemImage: "person.crop.circle") }
        .disabled(engine.status != .ready || engine.busy)
        .alert("Replace your career?", isPresented: $confirming) {
            Button("Choose a file", role: .destructive) { importing = true }
            Button("Cancel", role: .cancel) {}
        } message: { Text("The career you import takes the place of this one. Export this one first if you want to keep it.") }
        .modifier(KeepingTheCareer(asking: $replacing, exporting: $exporting))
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

/// Asks before a new career takes the place of this one, and saves this one to a file, on its own or first.
struct KeepingTheCareer: ViewModifier {
    @Environment(Engine.self) private var engine
    @Binding var asking: Bool
    @Binding var exporting: Bool
    /// How to get to Create your player, for a screen with a way of its own.
    var create: (() -> Void)?
    @State private var file: CareerFile?
    @State private var saving = false
    @State private var thenCreate = false   // after the export, go on to the new career

    func body(content: Content) -> some View {
        content
            .alert("Start a new career?", isPresented: $asking) {
                Button("Export this career first") { thenCreate = true; exporting = true }
                Button("Replace this career", role: .destructive) { toCreate() }
                Button("Cancel", role: .cancel) {}
            } message: { Text("The new career takes the place of \(engine.season?.player.name ?? "this player")'s, and you cannot get it back unless you export it first. Nothing changes until you have created the new player.") }
            .task(id: exporting) { if exporting { if let text = await engine.exportCareer() { file = CareerFile(text: text); saving = true } else { exporting = false } } }
            .onChange(of: saving) { if !saving { exporting = false } }
            .fileExporter(isPresented: $saving, document: file, contentTypes: [.plainText], defaultFilename: filename) { result in
                switch result {
                case .failure(let error): engine.message = error.localizedDescription
                case .success: if thenCreate { toCreate() }
                }
                thenCreate = false
            } onCancellation: { thenCreate = false }
    }

    /// The player and season, so that one backup does not look like another in Files.
    private var filename: String {
        guard let season = engine.season else { return "football-career" }
        return "\(season.player.name) \(season.seasonLabel) career".replacing("/", with: "-")
    }

    private func toCreate() {
        if let create { create() } else { engine.sheet = .create }
    }
}

struct CareerFile: FileDocument {
    static let readableContentTypes = [UTType.plainText]
    var text: String

    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws { text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
}
