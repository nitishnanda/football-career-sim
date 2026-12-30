import SwiftUI

/// The Season tab: everything about now, straight on black. Every text comes ready-made from GAME.view('season').
/// At the accessibility text sizes the parts that sit side by side go under each other instead.
struct SeasonView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        Screen(title: "Season", subtitle: engine.season?.when, titleMode: .inlineLarge, unread: engine.season?.unread) {
            Group {
                if let season = engine.season, let legacy = season.legacy {
                    RetiredView(name: season.player.name, legacy: legacy)
                } else if let season = engine.season {
                    let playing = season.phase == "play"
                    PlayerHeader(player: season.player, inTeam: playing, out: playing && !season.fitness.hasSuffix("%") ? season.fitness : nil)
                    if engine.sheet == nil { NoteCard() }
                    if season.pending != nil { WaitingCard() }
                    if season.phase == "youth", season.pending == nil { ActionButton("Next year") { await engine.act("yr") } }
                    if playing, season.pending == nil { NextMatch(next: season.next); SimButtons() }
                    if playing, let line = season.callUp { Text(line).font(.subheadline).foregroundStyle(Theme.secondary).accessibilityIdentifier("call-up") }
                    if let sim = engine.sim { SimCard(sim: sim) }
                    if let last = season.last { ScoreCard(match: last, isLast: true) }
                    if let ask = season.ask { Question(ask: ask) }
                    if let check = season.check { CheckIn(check: check, season: season) }
                    if !season.mail.isEmpty {
                        Card(title: "Messages", inset: .rows) {
                            ForEach(season.mail, id: \.id) { LinkRow(page: .message(id: $0.id), title: $0.title, note: $0.from, first: $0.id == season.mail.first?.id, identifier: "mail") }
                        }
                    }
                    if !season.recent.isEmpty { Ratings(matches: season.recent.prefix(10).reversed()) }
                    if let compare = season.compare { SeasonTable(compare: compare) }
                    if let league = season.league, !season.table.isEmpty { LeagueTable(name: league, places: season.nearMe) }
                    if playing { Training(season: season) }
                    if let shots = season.shots {
                        ShotMap(shots: shots)
                        if shots.heat.contains(where: { $0 > 0 }) { HeatMap(shots: shots) }
                    }
                    if !season.recent.isEmpty { RecentMatches(matches: season.recent) }
                    if !season.buzz.isEmpty { Reactions(items: season.buzz) }
                    if season.phase != "youth" { News(headlines: season.news) }
                }
            }
            .environment(\.flat, true)
            // what comes and goes with the state of the season fades, and the rest moves up for it
            .animation(still ? nil : .easeInOut(duration: 0.3), value: [engine.season?.phase, engine.season?.pending, engine.season?.callUp, engine.season?.last?.title, engine.season?.check?.text, engine.season?.ask?.title, engine.season?.injury?.id, engine.note, engine.sim == nil ? nil : "sim"])
        }
    }
}

/// Who he is and how he is doing. Before his first season he has no role.
private struct PlayerHeader: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let player: SeasonData.Player
    let inTeam: Bool
    /// Why he cannot play.
    let out: String?

    var body: some View {
        let tall = textSize.isAccessibilitySize, layout = tall ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 4) {
                Text(player.name).display(name: player.name, 46)
                Text(lines.joined(separator: "\n").stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary)
                if let out { Label(out, systemImage: "cross.case.fill").font(.subheadline.weight(.semibold)) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: tall ? .leading : .trailing, spacing: 0) {
                Text("\(player.ovr)").display(112, .largeTitle).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).rolls(with: player.ovr).padding(.vertical, -14)   // the font leaves room for accents
                if let change { Text(change).font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary) }
            }
            .fixedSize(horizontal: !tall, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([player.name, "overall \(player.ovr)"] + lines.map { $0.replacing(" · ", with: ", ") } + [change.map { $0 == "No change" ? $0 + " this season" : $0.replacing(" this season", with: " overall this season") }, out].compactMap(\.self)).joined(separator: ", "))
        .accessibilityIdentifier("me")
    }

    private var lines: [String] { ["Age \(player.age) · \(player.pos)", inTeam ? "\(player.club) · \(player.role)" : player.club] }

    private var change: String? {
        player.gain.map { $0 == 0 ? "No change" : "\($0.formatted(.number.sign(strategy: .always()))) this season" }
    }
}

/// Does not go dim while it is disabled, or the whole block would blink with every match.
private struct Steady: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.6 : 1) }
}

/// The next match, which a tap plays, with the way to skip ahead next to it. While it is on the screen the bar above the tab bar makes way for it.
private struct NextMatch: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize
    /// Nil when only the end of the season is left.
    let next: Fixture?
    @State private var there = false
    @State private var inView = false

    var body: some View {
        let tall = textSize.isAccessibilitySize, layout = tall ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 4))
        layout {
            Button { Task { await engine.act("next") } } label: {
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(engine.progress.map { "Playing the season, " + $0.formatted(.percent.precision(.fractionLength(0))) } ?? "Next match").font(.footnote.weight(.semibold)).multilineTextAlignment(.leading).foregroundStyle(.secondary)   // straight on a Text it is half of the first colour
                        Text(title).display(name: title, 46).multilineTextAlignment(.leading).contentTransition(.opacity)
                        Text(detail.whole(textSize)).font(.subheadline).multilineTextAlignment(.leading).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Group { if engine.busy { ProgressView().tint(nil) } else { Image(systemName: "play.fill").font(.title) } }.frame(minWidth: Theme.tap, minHeight: Theme.tap, alignment: tall ? .leading : .center)
                }
                .contentShape(.rect)
            }
            .accessibilityLabel("Play next match: " + ([next?.title ?? "End of the season"] + (next.map { [$0.comp, $0.date] } ?? [])).joined(separator: ", ").replacing(" · ", with: ", "))
            .accessibilityInputLabels(["Play", "Play next match"])
            .accessibilityIdentifier("next")
            Button { Task { await engine.act("blk") } } label: { Image(systemName: "forward.fill").font(.title3).frame(minWidth: Theme.tap, minHeight: Theme.tap, alignment: tall ? .leading : .center).contentShape(.rect) }
                .accessibilityLabel("Skip ahead")
                .accessibilityIdentifier("blk")
        }
        .buttonStyle(Steady())
        .disabled(!engine.canPlay)
        .block(.play)
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.35), value: title + detail)
        .onScrollVisibilityChange(threshold: 0.6) { inView = $0; tell() }
        .onAppear { there = true; tell() }
        .onDisappear { there = false; tell() }   // another page is on top
    }

    private func tell() { engine.nextShown = there && inView }

    private var title: String { next?.intl?.opp ?? next?.opp ?? "End of the season" }

    private var detail: String {
        guard let next else { return "Play on to finish it" }
        let comp = next.intl.map { [$0.nat, $0.comp, next.round ?? ""].filter { !$0.isEmpty }.joined(separator: " · ") } ?? next.comp
        return ((next.oppId == nil || next.neutral ? [] : [next.home ? "Home" : "Away"]) + [comp, next.date]).joined(separator: " · ")
    }
}

/// Several matches one after another, until something needs him.
private struct SimButtons: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        layout {
            ForEach([3, 10], id: \.self) { n in
                ActionButton("Sim \(n)", quiet: true, spoken: "Sim \(n) matches") { await engine.act("sim", n) }
            }
        }
    }
}

private struct SimCard: View {
    let sim: Sim

    var body: some View {
        Card(title: "Played \(sim.played) of \(sim.asked)", inset: .rows) {
            if let reason = sim.reason { Text(reason).font(.body.weight(.semibold)).padding(.vertical, 12).accessibilityIdentifier("sim-reason"); Line() }
            ForEach(Array(sim.results.enumerated()), id: \.offset) { index, game in
                if index > 0 { Line() }
                LinkRow(page: .match(key: game.report), title: "\(game.home) \(game.hg)–\(game.ag) \(game.away)", note: ["W": "Won", "D": "Drew", "L": "Lost"][game.result] ?? game.result, first: true, identifier: "sim-match")
            }
            Line()
            Row(label: "Minutes", value: "\(sim.minutes)", first: true)
            Row(label: "Goals and assists", value: "\(sim.goals) and \(sim.assists)")
            if let rating = sim.rating { Row(label: "Average rating", value: rating) }
            if let move = sim.position { Row(label: "League position", value: "\(move.from) to \(move.to)") }
            if let move = sim.ovr { Row(label: "Overall", value: "\(move.from) to \(move.to)") }
        }
    }
}

/// Someone wants an answer. Playing on leaves it unanswered.
private struct Question: View {
    @Environment(Engine.self) private var engine
    let ask: SeasonData.Ask

    var body: some View {
        Card(title: ask.title) {
            VStack(alignment: .leading, spacing: 14) {
                Text(ask.text).accessibilityIdentifier("question")
                ForEach(ask.options, id: \.index) { option in
                    VStack(alignment: .leading, spacing: 4) {
                        ActionButton(option.title, quiet: true, id: "say-\(option.index)") { await engine.act("say", option.index) }
                        Text(option.text).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
    }
}

/// After a block of matches. Playing on keeps the focus as it is.
private struct CheckIn: View {
    let check: SeasonData.CheckIn
    let season: SeasonData

    var body: some View {
        Card(title: "Training check-in") {
            Text(check.text).font(.subheadline).foregroundStyle(Theme.secondary).padding(.bottom, 12).accessibilityIdentifier("check-in")
            Line()
            Pair {
                Text(season.focus.map { "You are training \($0.label.lowercased())" } ?? "You have no training focus").multilineTextAlignment(.leading)
            } trailing: {
                FocusMenu(season: season, id: "change-focus") { Text("Change").fontWeight(.semibold).foregroundStyle(Theme.accent).frame(minWidth: Theme.tap, minHeight: Theme.tap, alignment: .trailing).contentShape(.rect) }
            }
            .padding(.bottom, -Theme.padding)   // the row has room of its own
        }
    }
}

/// The score of a match and what I did in it: the last one on the Season tab, where a tap opens its report, and at the top of every report.
struct ScoreCard: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let match: SeasonData.Last
    var isLast = false

    var body: some View {
        if isLast {
            NavigationLink(value: Page.match(key: match.report)) { inside }.buttonStyle(.plain)
                .accessibilityLabel(spoken + ". " + own + ". Match report").accessibilityInputLabels(["Last match", "Match report"]).accessibilityIdentifier("last-match")
        } else { inside }
    }

    private var inside: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group { if textSize.isAccessibilitySize { tall } else { wide } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
                .accessibilityIdentifier("score")
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                VStack(alignment: .leading, spacing: 6) {
                    Text(match.you).font(.subheadline).multilineTextAlignment(.leading)
                    ForEach(moments, id: \.icon) { moment in HStack(alignment: .firstTextBaseline, spacing: 8) { Image(systemName: moment.icon); Text(moment.at) }.font(.subheadline.bold()).monospacedDigit() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 12) {
                    if let rating = match.rating { RatingPill(rating: rating, large: true) }
                    if isLast { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.secondary) }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(own)
        }
        .block(Block(result: match.result))
    }

    /// His goals and assists with their minutes.
    private var moments: [(icon: String, at: String, spoken: String)] {
        [("soccerball", match.goalsAt, match.goals, "goal"), ("shoe.fill", match.assistsAt, match.assists, "assist")].compactMap { icon, at, count, word in
            at.map { (icon, $0, "\(count) \(word)\(count == 1 ? ", minute " : "s, minutes ")" + $0.replacing("'", with: "")) }
        }
    }

    private var own: String { match.you + moments.map { ". \($0.spoken)" }.joined() + (match.rating.map { ". Your rating \($0.rating)" } ?? "") }

    /// The score rolls when the last match becomes another one, and never in a report.
    private var rolling: String? { isLast ? match.report : nil }

    private var wide: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(((isLast ? "Last match · " : "") + match.title).whole(textSize)).frame(maxWidth: .infinity, alignment: .leading)
                Text(match.status)
            }
            .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            HStack(alignment: .center, spacing: 8) {
                side(match.home, match.homeId)
                Text("\(match.hg)–\(match.ag)").display(76, .largeTitle).monospacedDigit().lineLimit(1).fixedSize().rolls(with: rolling).padding(.vertical, -8)   // the font leaves room for accents
                side(match.away, match.awayId)
            }
            if !match.scorers.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    goals(home: true).frame(maxWidth: .infinity, alignment: .leading)
                    goals(home: false, alignment: .trailing).multilineTextAlignment(.trailing)
                }
            }
        }
    }

    private var tall: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) { if isLast { Text("Last match") }; Text(match.title.stacked(textSize)); Text(match.status) }
                .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            tallSide(match.home, match.homeId, match.hg, home: true)
            tallSide(match.away, match.awayId, match.ag, home: false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func side(_ name: String, _ id: Int?) -> some View {
        VStack(spacing: 6) {
            ClubBadge(name: name, clubId: id, size: 44).foregroundStyle(.white)
            Text(name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func tallSide(_ name: String, _ id: Int?, _ score: Int, home: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                ClubBadge(name: name, clubId: id).foregroundStyle(.white)
                Spacer()
                Text("\(score)").display(42, .largeTitle).monospacedDigit().rolls(with: rolling)
            }
            Text(name).font(.subheadline.weight(.semibold))
            goals(home: home)
        }
    }

    private func goals(home: Bool, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            ForEach(Array(match.scorers.filter { $0.home == home }.enumerated()), id: \.offset) { Text($1.text) }
        }
        .font(.footnote).foregroundStyle(.secondary)
    }

    private var spoken: String {
        func scored(_ home: Bool, _ club: String) -> String {
            let names = match.scorers.filter { $0.home == home }.map { $0.text.replacing("'", with: "") }
            return names.isEmpty ? "" : ". \(club) goals: " + names.joined(separator: ", ")
        }
        return (isLast ? "Last match, " : "") + "\(match.title.replacing(" · ", with: ", ")), \(match.status). \(match.home) \(match.hg), \(match.away) \(match.ag)" + scored(true, match.home) + scored(false, match.away)
    }
}

/// His ratings in the last matches, the newest at the right, each with its colour and number and a way to its report. A match he did not play in has a dash.
private struct Ratings: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.look) private var look
    let matches: [SeasonData.Match]

    var body: some View {
        Card(title: "Your last \(matches.count == 1 ? "rating" : "\(matches.count) ratings")", inset: .rows) {
            if textSize.isAccessibilitySize {
                ForEach(Array(matches.reversed().enumerated()), id: \.offset) { index, match in   // the newest first, like every list
                    if index > 0 { Line() }
                    link(match) { HStack(spacing: 12) { Text(match.opp).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading); RatingPill(rating: match.rating) }.padding(.vertical, 12) }
                }
            } else {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(Array(matches.enumerated()), id: \.offset) { _, match in link(match) { bar(match) } }
                }
                .padding(.top, 6)
            }
        }
    }

    private func link(_ match: SeasonData.Match, @ViewBuilder label: () -> some View) -> some View {
        PageLink(page: match.report.map { .match(key: $0) }, spoken: match.opp + (match.rating.map { ", your rating \($0.rating)" } ?? ", no rating"), identifier: "rating", label: label)
    }

    private func bar(_ match: SeasonData.Match) -> some View {
        VStack(spacing: 4) {
            Text(match.rating?.rating ?? "–").display(19, .footnote).monospacedDigit().foregroundStyle(match.rating == nil ? Theme.secondary : .white)
            RoundedRectangle(cornerRadius: look == .bold ? 5 : 2).fill(match.rating.map(Theme.rating) ?? Theme.divider)
                .frame(width: look == .bold ? nil : 4, height: match.rating.map { 10 + max(0, $0 - 4) / 6 * 70 } ?? 2)   // from 4 to 10, or a good and a bad match would look alike
            Text(ClubBadge.initials(match.opp)).font(.caption2.weight(.semibold)).foregroundStyle(Theme.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .bottom)
    }
}

/// His season in the numbers of his position, next to the player he competes with. The better one per 90 minutes is bold.
private struct SeasonTable: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .body) private var number = 64.0
    let compare: SeasonData.Compare

    var body: some View {
        Card(title: "This season", inset: .rows) {
            if compare.minutes == 0 { Text("No games yet").foregroundStyle(Theme.secondary) } else {
                Text(about.stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary).accessibilityLabel(about.replacing(" · ", with: ", ")).accessibilityIdentifier("season-about")
                if !textSize.isAccessibilitySize, !compare.rows.isEmpty {
                    line(Text(""), Text("Total"), Text("Per 90"), compare.rival.map { Text($0.name + " per 90") })
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary).multilineTextAlignment(.trailing)
                        .padding(.top, 10).padding(.bottom, 4)
                        .accessibilityHidden(true)   // each row says what its numbers are
                }
                ForEach(compare.rows, id: \.label) { row in
                    Line()
                    Group { if textSize.isAccessibilitySize { tall(row) } else { wide(row) } }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(spoken(row))
                        .accessibilityIdentifier("season-row")
                }
            }
        }
    }

    private var about: String { "\(compare.games) game\(compare.games == 1 ? "" : "s") · \(compare.minutes) minute\(compare.minutes == 1 ? "" : "s")" + (compare.avg.map { " · average rating \($0.formatted(.number.precision(.fractionLength(2))))" } ?? "") }

    private func line(_ label: some View, _ total: some View, _ per: some View, _ his: (some View)?) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: 8) {
            label.frame(maxWidth: .infinity, alignment: .leading)
            total.frame(width: number, alignment: .trailing)
            per.frame(width: number, alignment: .trailing)
            if compare.rival != nil { ZStack { his }.frame(width: number * 1.15, alignment: .trailing) }
        }
    }

    private func value(_ text: String, best: Bool) -> some View {
        Text(text).display(24, .body, strong: best).monospacedDigit().foregroundStyle(best ? .white : Theme.secondary).lineLimit(1).minimumScaleFactor(0.6)
    }

    private func wide(_ row: SeasonData.Compare.Row) -> some View {
        line(Text(row.label), value(row.total, best: false), value(row.per, best: row.best == 0), row.his.map { value($0, best: row.best == 1) }).padding(.vertical, 5).frame(minHeight: 38)
    }

    private func tall(_ row: SeasonData.Compare.Row) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(row.label)
            ForEach([("Total", row.total, false), ("Per 90", row.per, row.best == 0)] + (row.his.map { [("\(compare.rival?.name ?? "") per 90", $0, row.best == 1)] } ?? []), id: \.0) { name, number, best in
                VStack(alignment: .leading, spacing: 0) { Text(name).font(.footnote).foregroundStyle(Theme.secondary); value(number, best: best) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
    }

    private func spoken(_ row: SeasonData.Compare.Row) -> String {
        "\(row.label), \(row.total) in total, \(row.per) per 90 minutes" + (row.his.map { ". \(compare.rival?.full ?? ""), \($0) per 90 minutes" } ?? "") + (row.best.map { $0 == 0 ? ". You are better" : ". \(compare.rival?.name ?? "The other") is better" } ?? "")
    }
}

/// How fit he is and what he trains.
private struct Training: View {
    @Environment(Engine.self) private var engine
    let season: SeasonData
    @State private var progress: SeasonData.Progress?

    var body: some View {
        Card(title: "Training", inset: .rows) {
            Row(label: "Fitness", value: season.fitness, first: true)
            Line()
            FocusMenu(season: season, id: "focus") {
                Pair { Text(season.focus?.label ?? "No focus yet").foregroundStyle(.white).multilineTextAlignment(.leading) } trailing: { Text("Change").fontWeight(.semibold).foregroundStyle(Theme.accent) }.contentShape(.rect)
            }
            if let progress {
                if let note = progress.note { Line(); Text(note).font(.footnote).foregroundStyle(Theme.secondary).padding(.vertical, 12) }
                Changes(title: "Last month", span: progress.month)
                Changes(title: "Since August", span: progress.season)
            }
        }
        .task(id: engine.revision) { progress = try? await engine.view("progress") }
    }

}

/// What moved over one span: the four biggest changes, or all of them.
private struct Changes: View {
    let title: String
    let span: SeasonData.Progress.Span
    @State private var all = false

    var body: some View {
        Line()
        Text(([title] + [span.note ?? (span.rows.isEmpty ? "No changes." : nil)].compactMap(\.self)).joined(separator: ". "))
            .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).padding(.vertical, 12).accessibilityIdentifier("progress")
        ForEach(all ? span.rows : Array(span.rows.prefix(4)), id: \.label) { Row(label: $0.label, value: "\($0.from) to \($0.to) (\($0.change.formatted(.number.sign(strategy: .always()))))") }
        if span.rows.count > 4 {
            Line()
            Button(all ? "Show fewer" : "Show all \(span.rows.count) changes") { all.toggle() }
                .fontWeight(.semibold).foregroundStyle(Theme.accent).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .accessibilityLabel((all ? "Show fewer" : "Show all \(span.rows.count) changes") + ", " + title.lowercased())
        }
    }
}

private struct FocusMenu<Label: View>: View {
    @Environment(Engine.self) private var engine
    let season: SeasonData
    let id: String
    @ViewBuilder let label: Label

    var body: some View {
        Menu {
            ForEach(season.focuses, id: \.name) { group in
                if let name = group.name { Menu(name) { choices(group) } } else { choices(group) }
            }
        } label: { label }
        .menuOrder(.fixed)
        .disabled(engine.busy)
        .accessibilityLabel("Training focus")
        .accessibilityValue(season.focus?.label ?? "Choose")
        .accessibilityIdentifier(id)
    }

    private func choices(_ group: SeasonData.FocusGroup) -> some View {
        Picker(group.name ?? "Training focus", selection: Binding { season.focus?.key ?? "" } set: { key in Task { await engine.act("focus", key) } }) {
            ForEach(group.options, id: \.key) { Text($0.label).tag($0.key) }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

private struct RecentMatches: View {
    let matches: [SeasonData.Match]

    var body: some View {
        ShortList(title: "Recent matches", items: matches, limit: 4, all: "Show the last \(matches.count)") { match, first in
            if !first { Line() }
            RecentMatch(match: match)
        }
    }
}

private struct RecentMatch: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .footnote) private var circle = 28.0
    let match: SeasonData.Match

    var body: some View {
        PageLink(page: match.report.map { .match(key: $0) }, spoken: spoken, identifier: "recent-match") {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) { result; score; Spacer(minLength: 0); rating; arrow }
                    opponent
                }
                .padding(.vertical, 14)
            } else {
                HStack(spacing: 12) { result; opponent.frame(maxWidth: .infinity, alignment: .leading); score; rating; arrow }.padding(.vertical, 8).frame(minHeight: 62)
            }
        }
    }

    @ViewBuilder private var arrow: some View { if match.report != nil { Arrow() } }

    private var won: Bool { match.result == "W" }

    private var result: some View {
        Text(match.result).font(.footnote.bold()).foregroundStyle(won ? .black : .white)
            .frame(width: circle, height: circle)
            .background(won ? Theme.win : Theme.fill, in: .circle)
    }

    private var opponent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(match.opp)
            Text(match.note.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary)
            tally.padding(.top, 2)
        }
    }

    private var tally: Tally { Tally(goals: match.goals, assists: match.assists) }

    private var score: some View { Text("\(match.gf)–\(match.ga)").fontWeight(.semibold).monospacedDigit().fixedSize() }

    private var rating: some View { RatingPill(rating: match.rating) }

    private var spoken: String {
        let how = ["W": "Won", "L": "Lost"][match.result] ?? "Drew"
        return "\(how) \(match.gf) to \(match.ga) against \(match.opp). \(match.note.replacing(" · ", with: ", "))\(tally.spoken). " + (match.rating.map { "Your rating \($0.rating)" } ?? "No rating")
    }
}

/// The headlines about the player and what people posted under them.
private struct Reactions: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let items: [SeasonData.Buzz]

    var body: some View {
        ShortList(title: "About you", items: items, limit: 2, all: "Show the last \(items.count)") { item, first in
            if !first { Line() }
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.text.replacing("–", with: "\u{2060}–\u{2060}")).fontWeight(.bold)
                    Text(item.when.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary)
                }
                ForEach(item.posts.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.posts[i].from).font(.footnote).foregroundStyle(Theme.secondary)
                        Text(item.posts[i].text).font(.callout)
                    }
                    .padding(.leading, 12)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(([item.text + ". " + item.when.replacing(" · ", with: ", ") + "."] + item.posts.map { "\($0.from): \($0.text)" }).joined(separator: " "))
            .accessibilityIdentifier("reaction")
        }
    }
}

/// What happened elsewhere, newest first.
private struct News: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var icon = 28.0
    let headlines: [SeasonData.Headline]

    var body: some View {
        if headlines.isEmpty {
            Card(title: "Around the leagues") { Text("Headlines appear as the season goes on.").foregroundStyle(Theme.secondary) }
        } else {
            ShortList(title: "Around the leagues", items: headlines, limit: 5, all: "Show the last \(headlines.count)") { headline, first in
                if !first { Line() }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: SeasonData.Headline.icon(headline.kind)).font(.callout).foregroundStyle(Theme.secondary).frame(width: icon)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(headline.text.replacing("–", with: "\u{2060}–\u{2060}")).fontWeight(headline.kind == "me" ? .bold : .regular)   // no line break inside a score
                        Text(headline.when.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 12)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(headline.text + ". " + headline.when.replacing(" · ", with: ", "))
                .accessibilityIdentifier("headline")
            }
        }
    }
}

/// The three places around the player's club.
private struct LeagueTable: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var place = 30.0
    @ScaledMetric private var number = 56.0
    let name: String
    let places: [SeasonData.Place]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading(name)
            VStack(spacing: 0) {
                if !textSize.isAccessibilitySize {
                    columns("#", "Club", "P", "GD", "Pts", quiet: Theme.secondary, strong: .semibold)
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .padding(.top, 12).padding(.bottom, 8)
                        .accessibilityHidden(true)   // each row says what its numbers are
                }
                ForEach(places, id: \.pos) { row($0) }
            }
            .card()
            .clipShape(.rect(cornerRadius: Theme.radius))
        }
    }

    /// quiet is for the numbers that matter less: the place and the goal difference.
    private func columns(_ position: String, _ club: String, _ played: String, _ difference: String, _ points: String, quiet: Color, strong: Font.Weight) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(position).foregroundStyle(quiet).frame(width: place, alignment: .leading)
            Text(club).frame(maxWidth: .infinity, alignment: .leading)
            Text(played).foregroundStyle(quiet).frame(width: number * 0.6, alignment: .trailing)
            Text(difference).foregroundStyle(quiet).frame(width: number, alignment: .trailing)
            Text(points).fontWeight(strong).frame(width: number, alignment: .trailing)
        }
        .padding(.horizontal, Theme.padding)
        .monospacedDigit()
    }

    private func row(_ place: SeasonData.Place) -> some View {
        let difference = place.gd.formatted(.number.sign(strategy: .always(includingZero: false)))
        return VStack(spacing: 0) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(place.pos)  \(place.club)")
                    Text("P \(place.p) · GD \(difference) · \(place.pts) pts".stacked(textSize)).foregroundStyle(place.me ? .white : Theme.secondary)
                }
                .fontWeight(place.me ? .bold : .regular)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.padding).padding(.vertical, 12)
            } else {
                columns("\(place.pos)", place.club, "\(place.p)", difference, "\(place.pts)", quiet: place.me ? .white : Theme.secondary, strong: place.me ? .bold : .semibold)
                    .fontWeight(place.me ? .bold : .regular)
                    .padding(.vertical, 11)
            }
            if place.pos != places.last?.pos { Line() }
        }
        .mine(place.me)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Number \(place.pos), \(place.club), \(place.pts) point\(place.pts == 1 ? "" : "s"), played \(place.p), goal difference \(difference)" + (place.me ? ". Your club" : ""))
        .accessibilityIdentifier("table-row")
    }
}
