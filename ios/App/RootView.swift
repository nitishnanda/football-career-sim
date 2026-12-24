import SwiftUI

enum AppTab: String { case season, team, league, career, search }

struct RootView: View {
    @Environment(Engine.self) private var engine
    @State private var tab = Launch.tab

    var body: some View {
        @Bindable var engine = engine
        ZStack(alignment: .topLeading) {
            EngineHost(webView: engine.webView).frame(width: 1, height: 1).accessibilityHidden(true)
            TabView(selection: $tab) {
                Tab("Season", systemImage: "soccerball", value: .season) { SeasonView() }
                Tab("Team", systemImage: "tshirt", value: .team) { TeamView() }
                Tab("League", systemImage: "trophy", value: .league) { LeagueView() }
                Tab("Career", systemImage: "chart.line.uptrend.xyaxis", value: .career) { CareerView() }
                Tab(value: .search, role: .search) { SearchView() }
            }
            .tabBarMinimizeBehavior(.onScrollDown)
            .tabViewBottomAccessory { NextMatchBar() }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
        .sheet(item: $engine.sheet) { sheet in
            Group { switch sheet { case .create: CreateSheet(); case .decision: DecisionSheet() } }.tint(Theme.accent).preferredColorScheme(.dark)
        }
        .modifier(Messages(active: engine.sheet == nil))
    }
}

/// The bar above the tab bar: the next match, with play and skip, or a way back to a decision that is waiting. Next to a minimised tab bar there is no room for skip.
struct NextMatchBar: View {
    @Environment(Engine.self) private var engine
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                if let next, next.oppId != nil { ClubBadge(name: next.opp, clubId: next.oppId, size: 34) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.subheadline.weight(.semibold)).minimumScaleFactor(0.75)   // so "away" is not cut off in the small bar
                    Text(detail).font(.footnote).foregroundStyle(.white.opacity(0.88))
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title + ", " + detail)
            .accessibilityIdentifier("next-match")
            .accessibilityShowsLargeContentViewer { Text(title + ", " + detail) }
            HStack(spacing: 0) {
                if engine.busy {
                    ProgressView().frame(width: Theme.tap, height: Theme.tap)
                } else if engine.season?.pending != nil {
                    Button { engine.sheet = .decision } label: {
                        Text("Choose").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onAccent).fixedSize()
                            .padding(.horizontal, 14).frame(height: 36).background(Theme.accent, in: .capsule)
                            .frame(minHeight: Theme.tap).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("choose")
                    .accessibilityShowsLargeContentViewer()
                } else {
                    button("Play next match", "play.fill", "next") {
                        $0.font(.callout).foregroundStyle(canPlay ? Theme.onAccent : Theme.secondary)
                            .frame(width: 36, height: 36).background(canPlay ? Theme.accent : Theme.fill, in: .circle)
                    }
                }
                if placement != .inline, engine.season?.pending == nil { button("Skip ahead", "forward.fill", "blk") { $0.font(.callout).foregroundStyle(canPlay ? .white : Theme.secondary) } }
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)   // the bar has a fixed height; holding a finger on it shows the text large
    }

    private var canPlay: Bool { engine.status == .ready && !engine.busy && engine.season?.phase == "play" && engine.season?.pending == nil }

    /// Nil while a decision is waiting.
    private var next: Fixture? { engine.season?.pending == nil ? engine.season?.next : nil }

    private var title: String {
        if engine.progress != nil { return "Playing the season" }
        guard let season = engine.season else { return engine.status == .ready ? "No career yet" : "Getting ready" }
        if let next { return next.title }
        if season.pending != nil { return "Decision waiting" }
        return season.phase == "play" ? "End of the season" : season.player.name
    }

    private var detail: String {
        if let progress = engine.progress { return progress.formatted(.percent.precision(.fractionLength(0))) }
        guard let season = engine.season else { return "Football Career" }
        if let next { return "Next · " + next.round }
        if season.pending != nil { return "The game goes on after it" }
        return season.phase == "play" ? "Play on to finish it" : season.when
    }

    private func button(_ label: String, _ icon: String, _ action: String, look: (Image) -> some View) -> some View {
        Button { Task { await engine.act(action) } } label: {
            look(Image(systemName: icon)).frame(width: Theme.tap, height: Theme.tap).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!canPlay)
        .accessibilityLabel(label)
        .accessibilityIdentifier(action)
        .accessibilityShowsLargeContentViewer { Label(label, systemImage: icon) }
    }
}
