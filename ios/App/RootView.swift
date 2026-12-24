import SwiftUI

enum AppTab: String { case season, team, league, career, search }

struct RootView: View {
    @Environment(Engine.self) private var engine
    @State private var tab = Launch.tab

    var body: some View {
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
        .alert("Football Career", isPresented: Binding { engine.message != nil } set: { if !$0 { engine.message = nil } }) {
            Button("OK") {}
        } message: { Text(engine.message ?? "") }
    }
}

/// The bar above the tab bar: the next match, with play and skip. Next to a minimised tab bar there is only room for the opponent and play.
struct NextMatchBar: View {
    @Environment(Engine.self) private var engine
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.subheadline.weight(.semibold))
                if placement != .inline { Text(detail).font(.footnote).foregroundStyle(.secondary) }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title + ", " + detail)
            .accessibilityIdentifier("next-match")
            if engine.busy {
                ProgressView().frame(width: Theme.tap, height: Theme.tap)
            } else {
                button("Play next match", "play.fill", "next").foregroundStyle(canPlay ? Theme.accent : Theme.secondary)
                if placement != .inline { button("Skip ahead", "forward.fill", "blk") }
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 6)
    }

    private var canPlay: Bool { engine.status == .ready && !engine.busy && engine.season?.phase == "play" && engine.season?.pending == nil }

    private var title: String {
        guard let season = engine.season else { return engine.status == .ready ? "No career yet" : "Getting ready" }
        if let next = season.next, season.pending == nil { return next.title }
        if season.pending != nil { return "Decision waiting" }
        return season.phase == "play" ? "End of the season" : season.player.name
    }

    private var detail: String {
        guard let season = engine.season else { return "Football Career" }
        if let next = season.next, season.pending == nil { return "Next · " + next.round }
        if season.pending != nil { return "Open Season to choose" }
        return season.phase == "play" ? "Play on to finish it" : "Age \(season.player.age)"
    }

    private func button(_ label: String, _ icon: String, _ action: String) -> some View {
        Button { Task { await engine.act(action) } } label: {
            Image(systemName: icon).frame(width: Theme.tap, height: Theme.tap).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!canPlay)
        .accessibilityLabel(label)
        .accessibilityIdentifier(action)
    }
}
