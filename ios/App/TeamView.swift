import SwiftUI

/// The Team tab, from docs/plan/mockup/Team.dc.html. Every text comes ready-made from GAME.view('team').
/// At the accessibility text sizes the parts that sit side by side go under each other instead, and the pitch becomes a list.
struct TeamView: View {
    @Environment(Engine.self) private var engine
    @State private var part = Part.squad
    @State private var summary: String?

    private enum Part: String, CaseIterable { case squad = "Squad", stats = "Stats", fixtures = "Fixtures" }

    var body: some View {
        Screen(title: engine.season?.player.club ?? "Team", subtitle: summary, titleMode: .inlineLarge) {
            Loaded(name: "team") { (team: TeamData) in
                Group {
                    if team.squad.isEmpty {
                        Card { Text("Your team shows up here once you have joined an academy.") }
                    } else {
                        Picker("Show", selection: $part) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue) } }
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
        if let spot = team.spot { YourSpot(spot: spot) }
        LineUp(formation: team.formation, men: team.xi)
        ShortList(title: "Squad", items: team.squad, limit: 7, all: "Show all \(team.squad.count) players") { man in
            Entry(disc: Disc(text: man.pos, size: 36, style: .caption), title: man.name.mine(man.me), note: "Age \(man.age)", value: "\(man.ovr)", strong: man.me,
                  spoken: "\(man.name.mine(man.me)), \(man.job), age \(man.age), overall \(man.ovr)")
                .accessibilityIdentifier("squad-row")
        }
    }
}

/// The player against the man in his place. The one who starts is on the left, and the better number is white.
private struct YourSpot: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var side = 88.0
    let spot: TeamData.Spot

    private struct Measure { let label: String; let shown: [String]; let numbers: [Double] }

    private var lines: [Measure] {
        let men = spot.men
        return [Measure(label: "Overall", shown: men.map { "\($0.ovr)" }, numbers: men.map { Double($0.ovr) }),
                Measure(label: "Average rating", shown: men.map { $0.avg?.formatted(.number.precision(.fractionLength(2))) ?? "–" }, numbers: men.map { $0.avg ?? 0 }),
                Measure(label: "Goals", shown: men.map { "\($0.goals)" }, numbers: men.map { Double($0.goals) }),
                Measure(label: "Starts", shown: men.map { "\($0.starts)" }, numbers: men.map { Double($0.starts) })]
    }

    var body: some View {
        let names = spot.men.map(\.name), tall = textSize.isAccessibilitySize
        let sentence = "\(names[0]) \(spot.verb) \(spot.men[1].me ? "you" : names[1])"
        Card(title: "Your spot", inset: .rows) {
            Group {
                if tall {
                    Text(sentence).fontWeight(.bold).padding(.vertical, 12)
                } else {
                    columns(Text(names[0]).fontWeight(.bold), Text(spot.verb).font(.footnote), Text(names[1]).fontWeight(.bold)).padding(.top, 14).padding(.bottom, 12)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(sentence)
            .accessibilityIdentifier("spot")
            ForEach(lines, id: \.label) { line in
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

    private func number(_ line: Measure, _ side: Int) -> Text {
        let better = line.numbers[side] >= line.numbers[1 - side]
        return Text(line.shown[side]).fontWeight(better ? .bold : .regular).foregroundStyle(better ? .white : Theme.secondary).monospacedDigit()
    }

    private func spoken(_ line: Measure, _ side: Int) -> String { line.shown[side] == "–" ? "none yet" : line.shown[side] }

    private func columns(_ left: Text, _ middle: Text, _ right: Text) -> some View {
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
                if let formation { Text(formation).font(.subheadline).foregroundStyle(Theme.secondary).padding(.horizontal, 4).accessibilityLabel("Formation \(formation)") }
            }
            if tall {
                Card(inset: .rows) {
                    ForEach(Array(men.enumerated()), id: \.offset) { index, man in
                        if index > 0 { Line() }
                        Pair { Text(man.name.mine(man.me)).fontWeight(man.me ? .bold : .regular) } trailing: { Text("\(man.pos)  \(man.ovr)").foregroundStyle(Theme.secondary).monospacedDigit() }
                            .modifier(Spoken(man: man))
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
                        VStack(spacing: 4) {
                            Disc(text: "\(man.ovr)", size: 40, style: .subheadline, light: true)
                            Text(man.short).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                .padding(.horizontal, man.me ? 8 : 0).background(man.me ? Theme.fill : .clear, in: .capsule)
                        }
                        .frame(width: 78)
                        .modifier(Spoken(man: man))
                    }
                }
                .padding(.horizontal, row.count > 3 ? 2 : 14)
            }
        }
        .padding(.top, 14).padding(.bottom, 10)
        .frame(height: 420)
        .background { Markings().stroke(Theme.divider, lineWidth: 1.5) }
    }

    private struct Spoken: ViewModifier {
        let man: TeamData.Man
        func body(content: Content) -> some View {
            content.accessibilityElement(children: .ignore).accessibilityLabel("\(man.job), \(man.name.mine(man.me)), overall \(man.ovr)").accessibilityIdentifier("line-up")
        }
    }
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
                            Text(tile.value).font(.title.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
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
            Row(label: "Manager", value: team.manager ?? "–", first: true)
            Row(label: "Board expects", value: team.board ?? "–")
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
            ForEach(Array(men.enumerated()), id: \.offset) { Row(label: $1.name.mine($1.me), value: "\($1.value)", strong: $1.me, first: $0 == 0) }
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
            ShortList(title: "Coming up", items: coming, limit: 5, all: "Show all \(coming.count) matches") { match in
                let place = match.home ? "Home" : "Away"
                Entry(title: match.opp, note: match.note, value: place, spoken: "\(match.opp), \(place.lowercased()). \(match.note.replacing(" · ", with: ", "))")
                    .accessibilityIdentifier("coming-row")
            }
        }
        if !results.isEmpty {
            ShortList(title: "Results", items: results, limit: 7, all: "Show all \(results.count) results") { match in
                let score = "\(match.gf ?? 0)–\(match.ga ?? 0)", how = ["W": "Won", "L": "Lost"][match.result ?? ""] ?? "Drew"
                Entry(disc: Disc(text: match.result ?? "", size: 28, style: .footnote, light: match.result == "W"), title: match.opp, note: match.note, value: score,
                      spoken: "\(how) \(match.gf ?? 0) to \(match.ga ?? 0) against \(match.opp). \(match.note.replacing(" · ", with: ", "))")
                    .accessibilityIdentifier("result-row")
            }
        }
    }
}

// MARK: - Parts

/// A card with the first few of a list, and a button for the rest.
private struct ShortList<Item, RowView: View>: View {
    let title: String
    let items: [Item]
    let limit: Int
    let all: String
    @ViewBuilder let row: (Item) -> RowView
    @State private var open = false

    var body: some View {
        Card(title: title, inset: .rows) {
            ForEach(Array(items.prefix(open ? items.count : limit).enumerated()), id: \.offset) { index, item in
                if index > 0 { Line() }
                row(item)
            }
            if items.count > limit {
                Line()
                Button { open.toggle() } label: {
                    Text(open ? "Show fewer" : all).foregroundStyle(Theme.accent).multilineTextAlignment(.leading)
                        .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("more-" + title)
            }
        }
    }
}

/// A line of a list: a circle, a name with a note under it, and a value. VoiceOver reads it as one item.
private struct Entry: View {
    @Environment(\.dynamicTypeSize) private var textSize
    var disc: Disc?
    let title: String
    let note: String
    let value: String
    var strong = false
    let spoken: String

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    if let disc { HStack(spacing: 12) { disc; number } }
                    names
                    if disc == nil { number }
                }
                .padding(.vertical, 14)
            } else {
                HStack(spacing: 12) { disc; names.frame(maxWidth: .infinity, alignment: .leading); number }.padding(.vertical, 6).frame(minHeight: 60)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).fontWeight(strong ? .bold : .regular)
            Text(note.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private var number: some View { Text(value).fontWeight(.semibold).monospacedDigit().fixedSize() }
}

/// A few letters or a number in a circle, which grows with the text.
private struct Disc: View {
    let text: String
    @ScaledMetric private var size: CGFloat
    let style: Font.TextStyle
    let light: Bool

    init(text: String, size: CGFloat, style: Font.TextStyle, light: Bool = false) {
        self.text = text; self.style = style; self.light = light
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    var body: some View {
        Text(text).font(.system(style).bold()).monospacedDigit().foregroundStyle(light ? .black : .white).lineLimit(1).minimumScaleFactor(0.7)
            .frame(width: size, height: size)
            .background(light ? Theme.win : Theme.fill, in: .circle)
    }
}

private extension String {
    func mine(_ me: Bool) -> String { me ? self + " (you)" : self }
}
