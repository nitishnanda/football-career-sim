import SwiftUI

/// The match he has just played, told in order: the line-ups before kick-off, the minutes going by, then full time.
/// The engine has already played it, so nothing here changes anything, and Skip is always there.
struct MatchdayView: View {
    enum Stage { case before, live, after }

    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityVoiceOverEnabled) private var voiced
    @Environment(\.accessibilityReduceMotion) private var still
    let match: MatchData
    @State private var stage = Stage.before
    /// How far the match has got: 0 at kick-off, 1 at the end.
    @State private var at = 0.0
    @State private var report = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch stage {
                case .before: before
                case .live: live
                case .after: after
                }
            }
            .padding(Theme.padding)
        }
        .safeAreaInset(edge: .bottom) { buttons.padding(Theme.padding).background(.black) }
        .background(.black)
        .environment(\.flat, false)
        .animation(still ? nil : .easeInOut(duration: 0.3), value: stage)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("matchday")
        .sensoryFeedback(.impact(weight: .medium), trigger: stage)   // kick-off and full time
        // each thing as it happens: his own goals and assists most of all, then cards, then the rest
        .sensoryFeedback(trigger: shown.count) { old, new in
            guard stage == .live, new > old, !voiced, !still, let event = shown.last else { return nil }
            if event.me, event.kind == "goal" { return .success }
            if event.me, event.kind == "yellow" { return .warning }
            if event.me, event.kind == "off" { return .warning }
            return .impact(weight: .light)
        }
        .task(id: stage) {
            guard stage == .live else { return }
            // VoiceOver and Reduce Motion get the whole match at once
            if voiced || still { at = 1; return }
            while at < 1 {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                at = min(1, at + 1 / 120)   // twelve seconds for the match
            }
            stage = .after
        }
        .sheet(isPresented: $report) {
            NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 16) { MatchPage(match: match) }.padding(Theme.padding) }.toolbar { Button("Done") { report = false } } }
                .tint(Theme.accent).preferredColorScheme(.dark)
        }
    }

    private var me: MatchData.Man? { match.teams.flatMap(\.men).first(where: \.me) }
    private var role: String { me.map { $0.sub ? "You are on the bench" : "You start" } ?? "You are not in the squad" }

    // MARK: - Before

    @ViewBuilder private var before: some View {
        VStack(spacing: 12) {
            Text(match.score.title).font(.headline).foregroundStyle(Theme.secondary)
            HStack(alignment: .top, spacing: 16) {
                side(match.score.home, match.score.homeId)
                Text("v").font(.title2.bold()).padding(.top, 24)
                side(match.score.away, match.score.awayId)
            }
            Text(role).font(.title3.weight(.bold)).foregroundStyle(Theme.accent).accessibilityIdentifier("role")
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
        ForEach(([match.teams[match.my]] + match.teams.enumerated().filter { $0.offset != match.my }.map(\.element)).filter { !$0.men.isEmpty }, id: \.home) { team in
            Card(title: team.name) {
                let starters = team.men.filter { !$0.sub }, bench = team.men.filter(\.sub)
                ForEach(Array(starters.enumerated()), id: \.offset) { row($1) }
                if !bench.isEmpty {
                    Text("Substitutes").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).padding(.top, 10)
                    ForEach(Array(bench.enumerated()), id: \.offset) { row($1) }
                }
            }
        }
    }

    private func side(_ name: String, _ id: Int?) -> some View {
        VStack(spacing: 8) {
            ClubBadge(name: name, clubId: id, size: 72)
            Text(name).font(.headline)
        }
        .frame(maxWidth: .infinity)
    }

    private func row(_ man: MatchData.Man) -> some View {
        HStack(spacing: 10) {
            Text(man.pos).font(.footnote).foregroundStyle(Theme.secondary).frame(width: 36, alignment: .leading)
            Text(man.me ? "\(man.name) (you)" : man.name).fontWeight(man.me ? .bold : .regular).foregroundStyle(man.me ? Theme.accent : .white)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Live

    private var shown: [MatchData.Event] { match.events.filter { $0.at <= at } }

    /// Minutes from where the half-time and full-time marks stand, so that stoppage time does not run the clock on.
    private var minute: Int {
        let half = match.ticks.first { $0.label == "HT" }?.at ?? 0.5, full = match.ticks.first { $0.label == "FT" }?.at ?? 1
        let m = at <= half ? at / half * 45 : at <= full ? 45 + (at - half) / (full - half) * 45 : 90 + (at - full) / max(1 - full, 0.01) * 30
        return max(1, Int(m.rounded(.down)))
    }

    @ViewBuilder private var live: some View {
        VStack(spacing: 10) {
            Text(match.score.title).font(.headline).foregroundStyle(Theme.secondary)
            Text("\(minute)'").display(64, .largeTitle).monospacedDigit().foregroundStyle(Theme.accent)
            Text("\(match.score.home) \(shown.last { $0.score != nil }?.score ?? "0–0") \(match.score.away)")
                .display(48, .largeTitle).monospacedDigit().contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        Card {
            if shown.isEmpty { Text("Kick-off").foregroundStyle(Theme.secondary) }
            ForEach(Array(shown.enumerated().reversed()), id: \.offset) { _, event in
                HStack(spacing: 12) {
                    Text(event.minute).monospacedDigit().foregroundStyle(Theme.secondary).frame(width: 52, alignment: .leading)
                    EventMark(event: event)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(event.title).fontWeight(event.me ? .bold : .regular).foregroundStyle(event.me ? Theme.accent : .white)
                        if let text = event.text { Text(text).font(.footnote).foregroundStyle(Theme.secondary) }
                    }
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(still ? nil : .spring(duration: 0.35), value: shown.count)
    }

    // MARK: - Full time

    @ViewBuilder private var after: some View {
        Text("Full time").display(48, .largeTitle).frame(maxWidth: .infinity)
        ScoreCard(match: match.score)
        if let best = match.best {
            Card(title: "Man of the match") {
                HStack {
                    Text(best.name).font(.title3.weight(.bold)).foregroundStyle(best.me ? Theme.accent : .white)
                    Spacer()
                    Text(best.rating.formatted(.number.precision(.fractionLength(1)))).font(.title3).monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
        ForEach(match.warnings, id: \.self) { Text($0).foregroundStyle(Theme.secondary) }
    }

    // MARK: -

    private var buttons: some View {
        VStack(spacing: 8) {
            switch stage {
            case .before:
                main("Kick off") { stage = .live }
                minor("Skip") { engine.matchday = nil }
            case .live:
                main("Skip to full time") { at = 1; stage = .after }
            case .after:
                main("Continue") { engine.matchday = nil }
                minor("Match report") { report = true }
            }
        }
    }

    private func main(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity, minHeight: Theme.tap) }
            .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(Theme.accent)
    }

    private func minor(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: Theme.tap).contentShape(.rect) }
            .buttonStyle(.plain).foregroundStyle(Theme.secondary)
    }
}

/// The ball, a substitution or a card.
struct EventMark: View {
    let event: MatchData.Event

    var body: some View {
        Group {
            switch event.kind {
            case "goal": Image(systemName: "soccerball")
            case "yellow": Image(systemName: "rectangle.portrait.fill").foregroundStyle(.yellow).accessibilityLabel("Yellow card")
            case "off" where event.title.hasSuffix("sent off"): Image(systemName: "rectangle.portrait.fill").foregroundStyle(.red).accessibilityLabel("Red card")
            case "on": Image(systemName: "arrow.up")
            default: Image(systemName: "arrow.down")
            }
        }
        .font(.system(size: 14, weight: .bold))
        .frame(width: 28, height: 28)
        .background(Theme.fill, in: .circle)
    }
}
