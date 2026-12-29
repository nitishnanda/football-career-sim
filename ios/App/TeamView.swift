import SwiftUI

/// The Team tab, from docs/plan/mockup/Team.dc.html. Every text comes ready-made from GAME.view('team').
/// At the accessibility text sizes the parts that sit side by side go under each other instead, and the pitch becomes a list.
struct TeamView: View {
    @Environment(Engine.self) private var engine
    @State private var part = Part.squad
    @State private var firstTeam = false   // while he is in the U18s: look at the first team instead
    @State private var summary: String?

    private enum Part: String, CaseIterable { case squad = "Squad", stats = "Stats", fixtures = "Fixtures" }

    var body: some View {
        Screen(title: engine.season?.player.club ?? "Team", subtitle: summary, titleMode: .inlineLarge) {
            Loaded(name: "team", params: firstTeam ? ["side": "first"] : [:]) { (team: TeamData) in
                Group {
                    if team.squad.isEmpty {
                        Card { Text(team.empty ?? "") }
                    } else {
                        if team.inYouth {
                            Picker("Team", selection: $firstTeam.animation(.easeInOut(duration: 0.2))) { Text("U18s").tag(false); Text("First team").tag(true) }
                                .pickerStyle(.segmented)
                                .controlSize(.large)
                        }
                        Picker("Show", selection: $part.animation(.easeInOut(duration: 0.2))) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue) } }
                            .pickerStyle(.segmented)
                            .controlSize(.large)
                        switch part {
                        case .squad: SquadPart(team: team)
                        case .stats: StatsPart(team: team)
                        case .fixtures: FixturesPart(team: team)
                        }
                    }
                }
                .onChange(of: team.summary, initial: true) { summary = team.summary }
            }
        }
    }
}

// MARK: - Squad

private struct SquadPart: View {
    let team: TeamData

    var body: some View {
        Chance(team: team)
        if let spot = team.spot { YourSpot(spot: spot) }
        if let trust = team.trust { ManagerTrust(manager: team.manager, trust: trust) }
        LineUp(formation: team.formation, men: team.xi)
        VStack(alignment: .leading, spacing: 20) {
            if let target = team.target {
                VStack(alignment: .leading, spacing: 4) {
                    Heading("Board target")
                    Text(target.goal).fontWeight(.semibold).padding(.top, 6)
                    Text(target.now).foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Board target: \(target.goal). \(target.now)")
                .accessibilityIdentifier("target")
            }
            LinkRow(page: .squad(first: team.inYouth && !team.youth), title: "Full squad", value: "\(team.squad.count) players", first: false, spoken: "Full squad, \(team.squad.count) players", identifier: "open-squad")
        }
    }
}

/// Everybody in the team, on a page of its own.
struct SquadPage: View {
    let team: TeamData

    var body: some View {
        PageTitle(title: "Full squad", note: team.club + (team.youth ? " U18" : "") + " · \(team.squad.count) players")
        Card(inset: .rows) {
            ForEach(Array(team.squad.enumerated()), id: \.offset) { index, man in
                LinkRow(page: .man(man.id, man.name, me: man.me), title: man.name.orYou(man.me), note: (["Age \(man.age)"] + (man.did.map { [$0] } ?? [])).joined(separator: " · "), value: "\(man.ovr)", strong: man.me, first: index == 0,
                        spoken: "\(man.name.orYou(man.me)), \(man.job), age \(man.age), overall \(man.ovr)" + (man.did.map { ", " + $0.replacing(" · ", with: ", ") } ?? ""), identifier: "squad-row") { Mark(text: man.pos, size: 36, style: .caption) }
            }
        }
    }
}

/// The big number: how likely he is to start the next match, with the opponent beside it.
private struct Chance: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var size = 100.0
    let team: TeamData

    var body: some View {
        if let start = team.start {
            let big = textSize.isAccessibilitySize
            let beside = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(spacing: 12))
            beside {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(start.pct)").display(size * 1.15, .largeTitle).rolls(with: start.pct)
                        Text("%").display(size * 0.52, .largeTitle)
                    }
                    .lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -size * 0.1)   // the font leaves room for accents
                    Text("chance to start").foregroundStyle(Theme.secondary)
                    Text(start.status).fontWeight(.semibold)
                    if let reason = start.reason { Text(reason).font(.footnote).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(start.pct) percent chance to start the next match. \(start.status)" + (start.reason.map { ". \($0)" } ?? ""))
                .accessibilityIdentifier("chance")
                let about = [start.place, start.comp].compactMap(\.self)
                PageLink(page: start.oppNo.map { .club(id: $0, name: start.opp) }, spoken: "Next match: \(start.opp), " + about.joined(separator: ", "), identifier: "opponent") {
                    VStack(alignment: big ? .leading : .center, spacing: 2) {
                        HStack(spacing: 8) { ClubBadge(name: start.opp, clubId: start.oppId, size: 56); if start.oppNo != nil { Arrow() } }.padding(.bottom, 4)
                        Text(start.opp).font(.headline)
                        ForEach(about, id: \.self) { Text($0).font(.footnote).foregroundStyle(Theme.secondary) }
                    }
                    .multilineTextAlignment(big ? .leading : .center)
                    .frame(width: big ? nil : 130)
                }
            }
        } else if let idle = team.idle {
            Text(idle).font(.title2.bold()).accessibilityIdentifier("idle")
        }
    }
}

private struct ManagerTrust: View {
    let manager: String?
    let trust: TeamData.Trust

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Heading("Manager trust")
            Pair { Text(manager ?? "The manager") } trailing: { Text(trust.word).fontWeight(.semibold) }
            Capsule().fill(Theme.fill).frame(height: 8).overlay(alignment: .leading) {
                GeometryReader { Capsule().fill(Theme.win).frame(width: $0.size.width * Double(trust.value) / 100) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Manager trust: \(trust.word), \(trust.value) out of 100")
        .accessibilityIdentifier("trust")
    }
}

/// The player against the man in his place. The one who starts is on the left, and the better number is white.
private struct YourSpot: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var side = 88.0
    let spot: TeamData.Spot

    var body: some View {
        let names = spot.men.map(\.name), tall = textSize.isAccessibilitySize
        let sentence = "\(names[0]) \(spot.verb) \(spot.men[1].me ? "you" : names[1])"
        VStack(alignment: .leading, spacing: 0) {
            Heading("Your spot").padding(.bottom, 6)
            Group {
                if tall {
                    VStack(alignment: .leading, spacing: 0) { name(0, .leading); Text(spot.verb).foregroundStyle(Theme.secondary); name(1, .leading) }.padding(.vertical, 8)
                } else {
                    columns(name(0, .center), Text(spot.verb).font(.footnote), name(1, .center))
                }
            }
            .accessibilityElement(children: .combine)   // VoiceOver offers the two pages as actions
            .accessibilityLabel(sentence)
            .accessibilityIdentifier("spot")
            ForEach(spot.rows, id: \.label) { line in
                Line()
                Group {
                    if tall {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(line.label).foregroundStyle(Theme.secondary)
                            ForEach(0..<2) { side in
                                HStack(alignment: .firstTextBaseline) { Text(names[side]); Spacer(); number(line, side) }
                            }
                        }
                        .padding(.vertical, 12)
                    } else {
                        columns(number(line, 0), Text(line.label).font(.subheadline), number(line, 1)).frame(minHeight: 44)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(line.label): \(names[0]) \(spoken(line, 0)), \(names[1]) \(spoken(line, 1))")
                .accessibilityIdentifier("spot-row")
            }
        }
    }

    private func name(_ side: Int, _ alignment: Alignment) -> some View {
        let man = spot.men[side]
        return PageLink(page: .man(man.id, man.full, me: man.me), spoken: man.name, identifier: "spot-name") {
            Text(man.name).fontWeight(.bold).padding(.vertical, 4).frame(maxWidth: .infinity, minHeight: 48, alignment: alignment)
        }
    }

    private func number(_ line: TeamData.Measure, _ side: Int) -> Text {
        let better = line.best == nil || line.best == side
        return Text(line.values[side]).fontWeight(better ? .bold : .regular).foregroundStyle(better ? .white : Theme.secondary).monospacedDigit()
    }

    private func spoken(_ line: TeamData.Measure, _ side: Int) -> String { line.values[side] == "–" ? "none yet" : line.values[side] }

    private func columns(_ left: some View, _ middle: Text, _ right: some View) -> some View {
        HStack(spacing: 8) {
            left.frame(width: side)
            middle.foregroundStyle(Theme.secondary).frame(maxWidth: .infinity)
            right.frame(width: side)
        }
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.7)
    }
}

private struct LineUp: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let formation: String?
    let men: [TeamData.Man]

    var body: some View {
        let tall = textSize.isAccessibilitySize
        let top = tall ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        VStack(alignment: .leading, spacing: 10) {
            top {
                Heading("Likely line-up").frame(maxWidth: .infinity, alignment: .leading)
                if let formation { Text(formation).font(.subheadline).foregroundStyle(Theme.secondary).accessibilityLabel("Formation \(formation)") }
            }
            if tall {
                Card(inset: .rows) {
                    ForEach(Array(men.enumerated()), id: \.offset) { index, man in
                        LinkRow(page: page(man), title: man.name.orYou(man.me), value: "\(man.pos)  \(man.ovr)", strong: man.me, first: index == 0, spoken: spoken(man), identifier: "line-up")
                    }
                }
            } else {
                Card { pitch }
            }
        }
    }

    private var pitch: some View {
        VStack(spacing: 0) {
            ForEach(0..<5) { line in
                let row = men.filter { $0.line == line }
                if line > 0 { Spacer(minLength: 0) }
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { index, man in
                        if index > 0, row.count > 2 { Spacer(minLength: 0) }
                        PageLink(page: page(man), spoken: spoken(man), identifier: "line-up") {
                            VStack(spacing: 4) {
                                Mark(text: "\(man.ovr)", size: 40, style: .subheadline, light: true)
                                Text(man.short).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                    .padding(.horizontal, man.me ? 8 : 0).background(man.me ? Theme.fill : .clear, in: .capsule)
                            }
                            .frame(width: 78)
                        }
                    }
                }
                .padding(.horizontal, row.count > 3 ? 2 : 14)
            }
        }
        .padding(.top, 14).padding(.bottom, 10)
        .frame(height: 420)
        .background { Markings().stroke(Theme.divider, lineWidth: 1.5) }
    }

    private func page(_ man: TeamData.Man) -> Page? { .man(man.id, man.name, me: man.me) }

    private func spoken(_ man: TeamData.Man) -> String { "\(man.job), \(man.name.orYou(man.me)), overall \(man.ovr)" }
}

/// The lines of a pitch: the outside, halfway, the circle and both penalty areas.
private struct Markings: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: 12)
        path.move(to: CGPoint(x: rect.minX + 1, y: rect.midY)); path.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.midY))
        path.addEllipse(in: CGRect(x: rect.midX - 42, y: rect.midY - 42, width: 84, height: 84))
        for (edge, inside) in [(rect.minY + 1, rect.minY + 57), (rect.maxY - 1, rect.maxY - 57)] {
            path.addLines([CGPoint(x: rect.midX - 80, y: edge), CGPoint(x: rect.midX - 80, y: inside), CGPoint(x: rect.midX + 80, y: inside), CGPoint(x: rect.midX + 80, y: edge)])
        }
        return path
    }
}

// MARK: - Stats

private struct StatsPart: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let team: TeamData

    var body: some View {
        let tiles = textSize.isAccessibilitySize ? [] : Array(team.stats.prefix(4)), rows = team.stats.dropFirst(tiles.count)
        Card(inset: .rows) {
            if !tiles.isEmpty {
                HStack(spacing: 0) {
                    ForEach(tiles, id: \.label) { tile in
                        VStack(spacing: 0) {
                            Text(tile.value).display(32).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                            Text(tile.label).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 14)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(tiles.map { "\($0.label) \($0.value)" }.joined(separator: ", "))
            }
            ForEach(Array(rows), id: \.label) { stat in
                Row(label: stat.label, value: stat.value, first: tiles.isEmpty && stat.label == team.stats.first?.label)
                    .accessibilityLabel(spoken(stat))
            }
        }
        leaders("Top scorers", team.scorers, none: "No goals yet")
        leaders("Most assists", team.assists, none: "No assists yet")
        Card(title: "The club", inset: .rows) {
            LinkRow(page: team.clubNo.map { .club(id: $0, name: team.club) }, title: team.club, note: team.youth ? nil : team.summary, first: true) { ClubBadge(name: team.club, clubId: team.clubId, size: 40) }
            if !team.youth {
                Row(label: "Manager", value: team.manager ?? "–")
                Row(label: "Board expects", value: team.board ?? "–")
            }
            Row(label: "Ground", value: team.ground ?? "–")
        }
    }

    /// "5–1–1" is won, drawn, lost.
    private func spoken(_ stat: TeamData.Stat) -> String {
        let record = stat.value.split(separator: "–")
        return record.count == 3 ? "\(stat.label): won \(record[0]), drawn \(record[1]), lost \(record[2])" : "\(stat.label), \(stat.value)"
    }

    private func leaders(_ title: String, _ men: [TeamData.Leader], none: String) -> some View {
        Card(title: title, inset: .rows) {
            if men.isEmpty { Text(none).foregroundStyle(Theme.secondary).frame(minHeight: 48) }
            ForEach(Array(men.enumerated()), id: \.offset) { index, man in
                LinkRow(page: .man(man.id, man.name, me: man.me), title: man.name.orYou(man.me), value: "\(man.value)", strong: man.me, first: index == 0,
                        spoken: "\(man.name.orYou(man.me)), \(man.value)", identifier: "top-row")
            }
        }
    }
}

// MARK: - Fixtures

private struct FixturesPart: View {
    let team: TeamData

    var body: some View {
        let coming = team.comingUp, results = team.results
        if coming.isEmpty {
            Card(title: "Coming up") { Text("No matches left this season.").foregroundStyle(Theme.secondary) }
        } else {
            ShortList(title: "Coming up", items: coming, limit: 5, all: "Show all \(coming.count) matches") { match, first in
                let place = match.neutral ? "Neutral" : match.home ? "Home" : "Away"
                LinkRow(page: page(match), title: match.opp, note: match.note, value: place, first: first, spoken: "\(match.opp), \(place.lowercased()). \(match.note.replacing(" · ", with: ", "))", identifier: "coming-row")
            }
        }
        if !results.isEmpty {
            ShortList(title: "Results", items: results, limit: 7, all: "Show all \(results.count) results") { match, first in
                let score = "\(match.gf ?? 0)–\(match.ga ?? 0)", how = ["W": "Won", "L": "Lost"][match.result ?? ""] ?? "Drew"
                LinkRow(page: page(match), title: match.opp, note: match.note, value: score, first: first,
                        spoken: "\(how) \(match.gf ?? 0) to \(match.ga ?? 0) against \(match.opp). \(match.note.replacing(" · ", with: ", "))", identifier: "result-row") {
                    Mark(text: match.result ?? "", size: 28, style: .footnote, light: match.result == "W")
                }
            }
        }
    }

    /// An opponent who is not drawn yet has none.
    private func page(_ match: TeamData.Match) -> Page? { match.oppNo.map { .club(id: $0, name: match.opp) } }
}
