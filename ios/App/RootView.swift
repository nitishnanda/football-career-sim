import SwiftUI

enum AppTab: String { case season, team, league, career, search }

struct RootView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize
    @AppStorage("look") private var look = Look.bold
    @State private var tab = Launch.tab
    // Demo deep links still open their requested tab. Landing tests use an isolated demo store.
    @State private var landing = !Launch.demo || ProcessInfo.processInfo.arguments.contains("-landing")

    /// Continue Career is on its way: the Season tab may be underneath, but nothing is shown over it yet.
    @State private var leaving: Leaving?

    private var covered: Bool { landing || leaving != nil }
    private var onLanding: Bool { landing && engine.status == .ready }

    private func resume(_ ball: BallPose?) {
        guard leaving == nil else { return }
        tab = .season
        leaving = Leaving(ball: ball)
    }

    private func arrive() {
        guard leaving != nil else { return }
        landing = false
        leaving = nil
        // Cancelling replacement may have dismissed the sheet for a pending decision.
        if engine.season?.promotion != nil { engine.sheet = .promotion }
        else if engine.season?.pending != nil { engine.sheet = .decision }
    }

    /// The block with the next match is on the screen.
    private var blocked: Bool { tab == .season && engine.nextShown }

    var body: some View {
        ZStack(alignment: .topLeading) {
            EngineHost(webView: engine.webView).frame(width: 1, height: 1).accessibilityHidden(true)
            if landing && engine.status == .loading {
                Color.black.ignoresSafeArea()
                    .accessibilityLabel("Getting the game ready")
            } else {
                // Built behind the landing page, so that leaving it does not stall on a first build.
                TabView(selection: $tab) {
                    Tab("Season", systemImage: "soccerball", value: .season) { SeasonView() }.badge(engine.season?.unread ?? 0)
                    Tab("Team", systemImage: "tshirt", value: .team) { TeamView() }
                    Tab("League", systemImage: "trophy", value: .league) { LeagueView() }
                    Tab("Career", systemImage: "chart.line.uptrend.xyaxis", value: .career) { CareerView() }
                    Tab(value: .search, role: .search) { SearchView() }
                }
                .tabBarMinimizeBehavior(blocked ? .never : .onScrollDown)   // or it can stay small at the top of the page, when the bar goes in the middle of a scroll
                .modifier(PlayBar(shown: engine.season?.phase != "retired" && !blocked, textSize: textSize))
                .opacity(onLanding ? 0 : 1)
                .allowsHitTesting(!onLanding)
                .accessibilityHidden(onLanding)
                if onLanding { CareerLanding(resume: resume) }
            }
            if let leaving { LeaveLanding(ball: leaving.ball, reveal: { landing = false }, done: arrive) }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: Binding { !covered && engine.matchday == nil && !engine.telling && engine.feats.isEmpty && engine.night == nil && engine.sheet == .promotion } set: { _ in }) { if let promotion = engine.season?.promotion { FirstTeamView(promotion: promotion) } }
        .sheet(item: Binding { engine.sheet == .promotion || engine.matchday != nil || engine.telling || !engine.feats.isEmpty || engine.night != nil || (covered && engine.sheet != .create && engine.sheet != .slots) ? nil : engine.sheet } set: { engine.sheet = $0 }) { sheet in
            Group { switch sheet { case .create: CreateSheet { landing = false }.modifier(FadeIn(on: landing)); case .decision: DecisionSheet(); case .club: StatsSheet(title: "Club career", of: "club"); case .country: StatsSheet(title: "My country", of: "country"); case .about: AboutSheet(); case .slots: SlotsSheet(); case .promotion: EmptyView() } }.tint(Theme.accent).preferredColorScheme(.dark)
        }
        .onChange(of: engine.slot) { landing = true }   // another slot is another career: back to the front door
        .modifier(Messages(active: engine.sheet == nil || (covered && engine.sheet != .create)))
        .task(id: engine.season?.ahead) { await Badges.shared.load(ahead: engine.season?.ahead ?? []) }
        .sensoryFeedback(trigger: engine.finished) { $1.shone ? .success : .impact(weight: .light) }
        // the match first, then what comes after it
        .overlay {
            if let match = engine.matchday { MatchdayView(match: match).id(match.score.report).transition(.opacity) }
            else if !engine.telling, !engine.feats.isEmpty { FeatView(feats: engine.feats).transition(.opacity) }
            else if !engine.telling, let night = engine.night { AwardsNight(night: night).transition(.opacity) }
            else if !engine.telling, let moment = engine.moment { CompetitionMoment(moment: moment).transition(.opacity) }
        }
        .animation(.easeInOut(duration: 0.3), value: engine.moment)
        .animation(.easeInOut(duration: 0.3), value: engine.matchday == nil)
        .animation(.easeInOut(duration: 0.3), value: engine.feats)
        .animation(.easeInOut(duration: 0.3), value: engine.night)
        .environment(\.look, look)
    }
}

/// The bar, where it has something to add. iOS 26.0 cannot hide it for a moment, so there it only goes for good, once he has retired.
/// iOS does not animate the switch, so what is inside fades before it goes and after it comes.
private struct PlayBar: ViewModifier {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var still
    let shown: Bool
    let textSize: DynamicTypeSize
    @State private var there = false
    @State private var seen = false

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 26.1, *) { content.tabViewBottomAccessory(isEnabled: there) { bar } }
            else if engine.season?.phase == "retired" { content }
            else { content.tabViewBottomAccessory { NextMatchBar(textSize: textSize) } }
        }
        .onChange(of: shown, initial: true) { _, shown in
            if shown { there = true }
            withAnimation(.easeOut(duration: 0.2)) { seen = shown } completion: { if !self.shown { there = false } }
        }
    }

    private var bar: some View {
        NextMatchBar(textSize: textSize).opacity(seen ? 1 : 0).offset(y: seen || still ? 0 : 8)
            .onAppear { if shown { withAnimation(.easeOut(duration: 0.2)) { seen = true } } }
    }
}

extension Engine {
    var canPlay: Bool { status == .ready && !busy && season?.phase == "play" && season?.pending == nil }
}

/// The bar above the tab bar: the next match, with play and skip, or a way back to a decision that is waiting. Next to a minimised tab bar there is no room for skip.
struct NextMatchBar: View {
    @Environment(Engine.self) private var engine
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @Environment(\.accessibilityReduceMotion) private var still
    let textSize: DynamicTypeSize   // from outside the bar, because iOS 26 limits it in here

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                if let next, let id = next.intl.map(\.oppId) ?? next.oppId, !textSize.isAccessibilitySize { ClubBadge(name: next.intl?.opp ?? next.opp, clubId: id, size: 34).id(id).transition(.opacity) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
                    if !textSize.isAccessibilitySize { Text(detail).font(.footnote).lineLimit(1) }
                }
                .contentTransition(.opacity)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.2)   // the bar has a fixed height: the text grows until it is full, and is never cut off
                .frame(maxWidth: .infinity, maxHeight: Theme.tap, alignment: .leading)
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
                        Text("Choose").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onAccent).lineLimit(1).minimumScaleFactor(0.3)
                            .frame(width: textSize.isAccessibilitySize ? 80 : nil).padding(.horizontal, 14).frame(height: 36).background(Theme.accent, in: .capsule)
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
        .dynamicTypeSize(textSize)
        .background(Theme.card, in: .capsule)   // or the list shows through the glass, behind the text
        .animation(still ? nil : .easeInOut(duration: 0.35), value: title + detail)
    }

    private var canPlay: Bool { engine.canPlay }

    /// Nil while a decision is waiting.
    private var next: Fixture? { engine.season?.pending == nil ? engine.season?.next : nil }

    private var title: String {
        if engine.progress != nil { return "Playing the season" }
        guard let season = engine.season else { return engine.status == .ready ? "No career yet" : "Getting ready" }
        if let next { return next.headline }
        if season.pending != nil { return "Decision waiting" }
        return season.phase == "play" ? "End of the season" : season.player.name
    }

    private var detail: String {
        if let progress = engine.progress { return progress.formatted(.percent.precision(.fractionLength(0))) }
        guard let season = engine.season else { return "Football Career" }
        if let next { return [next.name, next.round].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · ") }
        if season.pending != nil { return "Game on hold" }
        return season.phase == "play" ? "Play on to finish it" : season.when
    }

    private func button(_ label: String, _ icon: String, _ action: String, look: (Image) -> some View) -> some View {
        Button { Task { await engine.act(action) } } label: {
            look(Image(systemName: icon)).dynamicTypeSize(...DynamicTypeSize.xLarge).frame(width: Theme.tap, height: Theme.tap).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!canPlay)
        .accessibilityLabel(label)
        .accessibilityIdentifier(action)
        .accessibilityShowsLargeContentViewer { Label(label, systemImage: icon) }
    }
}

/// The full screen for a moment when the next match is in another competition. It leaves by itself, except under VoiceOver, and a tap skips it.
private struct CompetitionMoment: View {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.accessibilityVoiceOverEnabled) private var voiced
    let moment: Moment
    @State private var there = false

    var body: some View {
        ViewThatFits(in: .vertical) { inside; ScrollView { inside } }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black)
            .contentShape(.rect)
            .onTapGesture { engine.moment = nil }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits([.isButton, .isModal])
            .accessibilityHint("Closes")
            .accessibilityAction { engine.moment = nil }
            .accessibilityIdentifier("competition-moment")
            .sensoryFeedback(.impact(weight: .medium), trigger: there) { $1 }
            .task(id: moment) {
                there = false
                withAnimation(still ? nil : .spring(duration: 0.5, bounce: 0.25)) { there = true }
                AccessibilityNotification.ScreenChanged().post()
                guard !voiced else { return }
                try? await Task.sleep(for: .seconds(2))
                if !Task.isCancelled { engine.moment = nil }
            }
    }

    private var inside: some View {
        VStack(spacing: 14) {
            Text(moment.lead).font(.headline).foregroundStyle(Theme.secondary)
            ClubBadge(name: moment.badgeName, clubId: moment.badge, size: 132, league: moment.league)
                .scaleEffect(there || still ? 1 : 0.6)
            Text(moment.name).display(54, .largeTitle)
            if !moment.round.isEmpty { Text(moment.round).font(.title3.weight(.semibold)) }
            Text(moment.match).foregroundStyle(Theme.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(Theme.padding * 2)
        .opacity(there || still ? 1 : 0)
        .offset(y: there || still ? 0 : 24)
    }
}
