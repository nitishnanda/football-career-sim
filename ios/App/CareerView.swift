import Charts
import SwiftUI

/// The Career tab, from docs/plan/mockup/Career.dc.html. At the accessibility text sizes the parts that sit side by side go under each other instead.
struct CareerView: View {
    @Environment(Engine.self) private var engine
    @State private var when: String?

    var body: some View {
        Screen(title: "Career", subtitle: engine.season == nil ? nil : when, titleMode: .inlineLarge) {
            Loaded(name: "career") { (career: CareerData) in
                Player(career: career).onChange(of: career.when, initial: true) { when = career.when }
                Attributes(attributes: career.attributes)
                if let age = engine.season?.player.age { Peaks(peaks: career.peaks, age: age) }
                if engine.season?.phase != "retired" {
                    Card(title: "Contract", inset: .rows) {
                        Row(label: "Wage", value: career.contract.wage.map { "€\($0.formatted())k a week" } ?? "None", first: true)
                        Row(label: "Runs until", value: career.contract.until.map(String.init) ?? "No contract")
                        Row(label: "Market value", value: career.value)
                    }
                }
                Trophies(trophies: career.trophies)
                Country(country: career.country)
                if !career.seasons.isEmpty { Seasons(seasons: career.seasons) }
            }
        }
    }
}

private struct Player: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .title) private var ring = 76.0
    let career: CareerData

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16)) : AnyLayout(HStackLayout(spacing: 16))
        Card {
            layout {
                ZStack {
                    Circle().stroke(Theme.fill, lineWidth: 6)
                    Circle().trim(from: 0, to: Double(career.ovr) / 100).stroke(Theme.win, style: .init(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text("\(career.ovr)").font(.title.bold()).monospacedDigit()
                }
                .padding(3)
                .frame(width: ring, height: ring)
                VStack(alignment: .leading, spacing: 0) {
                    Text(career.name).font(.title2.bold())
                    Group { Text(career.about.stacked(textSize)); Text(career.country.name) }.font(.subheadline).foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(career.name), overall \(career.ovr). \(career.about.replacing(" · ", with: ", ")), \(career.country.name)")
        .accessibilityIdentifier("player")
    }
}

/// Six groups. Pressing one shows what it is made of and closes the one that was open. A goalkeeper's groups have no parts.
private struct Attributes: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var name = 92.0
    @ScaledMetric private var number = 28.0
    let attributes: [CareerData.Attribute]
    @State private var open: String?

    var body: some View {
        Card(title: "Attributes", inset: .rows) {
            ForEach(attributes, id: \.key) { group in
                if group.key != attributes.first?.key { Line() }
                if group.parts.isEmpty {
                    row(group).accessibilityElement(children: .ignore).accessibilityLabel(group.label).accessibilityValue("\(group.value)")
                } else {
                    let isOpen = open == group.key
                    Button { withAnimation(calm ? nil : .snappy) { open = isOpen ? nil : group.key } } label: { row(group).contentShape(.rect) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(group.label)
                        .accessibilityValue("\(group.value), \(isOpen ? "expanded" : "collapsed")")
                        .accessibilityIdentifier("attribute-" + group.key)
                    if isOpen { parts(group) }
                }
            }
        }
    }

    @ViewBuilder private func row(_ group: CareerData.Attribute) -> some View {
        let label = Text(group.label), value = Text("\(group.value)").fontWeight(.semibold).monospacedDigit()
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) { label.frame(maxWidth: .infinity, alignment: .leading); value }
                HStack(spacing: 12) { bar(group.value); if !group.parts.isEmpty { arrow(group) } }   // next to a long name there is no room for the arrow
            }
            .padding(.vertical, 14)
        } else {
            HStack(spacing: 12) {
                label.lineLimit(1).frame(width: name, alignment: .leading)
                bar(group.value)
                value.frame(width: number, alignment: .trailing)
                if !group.parts.isEmpty { arrow(group).frame(width: 14) }
            }
            .frame(minHeight: 48)
        }
    }

    private func arrow(_ group: CareerData.Attribute) -> some View {
        Image(systemName: "chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent).rotationEffect(.degrees(open == group.key ? 180 : 0))
    }

    private func bar(_ value: Int) -> some View {
        Capsule().fill(Theme.fill).frame(height: 6)
            .overlay(alignment: .leading) { GeometryReader { Capsule().fill(Theme.win).frame(width: $0.size.width * Double(value) / 100) } }
    }

    private func parts(_ group: CareerData.Attribute) -> some View {
        VStack(spacing: 0) {
            ForEach(group.parts, id: \.key) { part in
                HStack(spacing: 12) {
                    Text(part.label).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(part.value)").monospacedDigit()
                }
                .font(.subheadline)
                .frame(minHeight: 30)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("part")
            }
        }
        .padding(.trailing, 26)   // so the numbers line up with the group's
        .padding(.bottom, 12)
    }
}

/// The ages at which each side of his game is at its best, with a line at his own age.
private struct Peaks: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var height = 38.0
    @ScaledMetric(relativeTo: .subheadline) private var name = 84.0
    @ScaledMetric(relativeTo: .subheadline) private var years = 54.0
    let peaks: [CareerData.Peak]
    let age: Int

    var body: some View {
        Card(title: "When you peak", inset: .rows) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 20) {
                    if ages.contains(age) { Text(you).font(.subheadline.weight(.semibold)) }
                    ForEach(peaks, id: \.key) { peak in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(peak.label)
                            Text(range(peak)).foregroundStyle(Theme.secondary).monospacedDigit()
                            chart([peak]).frame(height: 24)
                        }
                        .font(.subheadline)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(spoken(peak))
                        .accessibilityIdentifier("peak")
                    }
                }
                .padding(.vertical, 16)
            } else {
                HStack(spacing: 0) {   // the chart's own axis labels lie on top of the bars
                    VStack(spacing: 0) { ForEach(peaks, id: \.key) { Text($0.label).frame(width: name, height: height, alignment: .leading) } }
                    chart(peaks).frame(height: height * Double(peaks.count))
                    VStack(spacing: 0) { ForEach(peaks, id: \.key) { Text(range($0)).monospacedDigit().foregroundStyle(Theme.secondary).frame(width: years, height: height, alignment: .trailing) } }
                }
                .font(.subheadline)
                .lineLimit(1)
                .accessibilityElement(children: .ignore)
                .accessibilityChildren {
                    VStack(spacing: 0) { ForEach(peaks, id: \.key) { Rectangle().frame(height: height).accessibilityLabel(spoken($0)).accessibilityIdentifier("peak") } }
                }
                .padding(.top, 34)
                .padding(.bottom, 10)
            }
        }
    }

    private func chart(_ peaks: [CareerData.Peak]) -> some View {
        Chart {
            ForEach(peaks, id: \.key) { peak in
                BarMark(xStart: .value("From", ages.lowerBound), xEnd: .value("To", ages.upperBound), y: .value("Side", peak.key), height: 12).foregroundStyle(Theme.fill)
                BarMark(xStart: .value("From", peak.from), xEnd: .value("To", peak.to + 1), y: .value("Side", peak.key), height: 12).foregroundStyle(Theme.win)
            }
            .cornerRadius(6)
            if ages.contains(age) {
                RuleMark(x: .value("Age", Double(age) + 0.5)).foregroundStyle(.white).lineStyle(.init(lineWidth: 2))   // the middle of that year
                    .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        if peaks.count > 1 { Text(you).font(.footnote.weight(.semibold)) }
                    }
            }
        }
        .chartXScale(domain: ages)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: peaks.map(\.key))
    }

    /// 16 to 40, or longer for somebody who peaks or plays later. A child is not on it yet.
    private var ages: ClosedRange<Int> { 16...max(40, age + 1, (peaks.map(\.to).max() ?? 0) + 1) }
    private var you: String { "You, \(age)" }
    private func range(_ peak: CareerData.Peak) -> String { "\(peak.from)–\(peak.to)" }
    private func spoken(_ peak: CareerData.Peak) -> String {
        "\(peak.label), best from age \(peak.from) to \(peak.to). " + (age < peak.from ? "Still to come" : age > peak.to ? "Behind you" : "You are there now, at \(age)")
    }
}

private struct Trophies: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let trophies: [CareerData.Trophy]

    var body: some View {
        Card(title: "Trophies", inset: .rows) {
            if trophies.isEmpty { Text("Nothing won yet").foregroundStyle(Theme.secondary).frame(minHeight: 48) }
            ForEach(trophies, id: \.name) { trophy in
                if trophy.name != trophies.first?.name { Line() }
                HStack(alignment: textSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: 12) {
                    if !textSize.isAccessibilitySize {
                        Image(systemName: trophy.kind == "award" ? "medal.fill" : "trophy.fill").frame(width: 40, height: 40).background(Theme.fill, in: .circle)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(trophy.name)
                        Text(trophy.seasons.joined(separator: ", ")).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(trophy.count)").fontWeight(.semibold).monospacedDigit()
                }
                .padding(.vertical, 10)
                .frame(minHeight: 60)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(trophy.name), won \(trophy.count == 1 ? "once" : "\(trophy.count) times"): \(trophy.seasons.joined(separator: ", "))")
                .accessibilityIdentifier("trophy")
            }
        }
    }
}

private struct Country: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let country: CareerData.Country

    var body: some View {
        let average = country.avg?.formatted(.number.precision(.fractionLength(2)))
        let shown = [("Caps", "\(country.caps)"), ("Goals", "\(country.goals)"), ("Assists", "\(country.assists)"), ("Rating", average ?? "–")]
        Card(title: country.name, inset: .rows) {
            if textSize.isAccessibilitySize {
                ForEach(shown, id: \.0) { Row(label: $0, value: $1, first: $0 == "Caps") }
            } else {
                HStack(spacing: 0) {
                    ForEach(shown, id: \.0) { name, value in
                        VStack(spacing: 0) {
                            Text(value).font(.title.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                            Text(name).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 14)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Caps \(country.caps), goals \(country.goals), assists \(country.assists), " + (average.map { "average rating \($0)" } ?? "no rating yet"))
                .accessibilityIdentifier("country")
            }
        }
    }
}

/// Newest first. The childhood years are behind a button once there is something better to show.
private struct Seasons: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var year = 56.0
    @ScaledMetric(relativeTo: .subheadline) private var apps = 38.0
    @ScaledMetric(relativeTo: .subheadline) private var number = 32.0
    @ScaledMetric(relativeTo: .subheadline) private var rating = 54.0
    @State private var all = false
    let seasons: [CareerData.Season]

    var body: some View {
        let played = seasons.filter { $0.ovr != nil }, shown = all || played.isEmpty ? seasons : played
        Card(title: "Seasons", inset: .rows) {
            if !tall {
                columns("Season", "Club", "Apps", "G", "A", "Rating", club: Theme.secondary)
                    .font(.footnote.weight(.semibold))
                    .padding(.top, 12).padding(.bottom, 8)
                    .accessibilityHidden(true)   // each row says what its numbers are
            }
            ForEach(shown, id: \.season) { season in
                row(season)
                if season.season != shown.last?.season { Line() }
            }
            if shown.count < seasons.count {
                Line()
                Button { all = true } label: {
                    Text("Show childhood seasons").multilineTextAlignment(.leading).foregroundStyle(Theme.accent).padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Six columns run out of room before the accessibility sizes start.
    private var tall: Bool { textSize >= .xxLarge }

    private func columns(_ season: String, _ name: String, _ games: String, _ goals: String, _ assists: String, _ average: String, club: Color = .white) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(season).frame(width: year, alignment: .leading)
            Text(name).foregroundStyle(club).frame(maxWidth: .infinity, alignment: .leading)
            Text(games).frame(width: apps, alignment: .trailing)
            Text(goals).frame(width: number, alignment: .trailing)
            Text(assists).frame(width: number, alignment: .trailing)
            Text(average).fontWeight(.semibold).foregroundStyle(club).frame(width: rating, alignment: .trailing)
        }
        .foregroundStyle(Theme.secondary)
        .monospacedDigit()
    }

    private func row(_ season: CareerData.Season) -> some View {
        let average = season.avg?.formatted(.number.precision(.fractionLength(2))), club = season.club + (season.loan ? " (loan)" : "")
        let numbers = [(season.apps, "app"), (season.goals, "goal"), (season.assists, "assist")].map { "\($0) \($1)" + ($0 == 1 ? "" : "s") }
        return Group {
            if tall {
                VStack(alignment: .leading, spacing: 4) {
                    Text(season.season).foregroundStyle(Theme.secondary)
                    Text(club).fontWeight(.semibold)
                    Text((numbers + (average.map { ["rating \($0)"] } ?? [])).joined(separator: " · ").stacked(textSize)).foregroundStyle(Theme.secondary)
                }
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
            } else {
                columns(String(season.season.dropFirst(2)), club, "\(season.apps)", "\(season.goals)", "\(season.assists)", average ?? "–").font(.subheadline).padding(.vertical, 13)
            }
        }
        .contentShape(.accessibility, .rect)   // or a finger finds only the text, not the whole row
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(season.season), \(club), \(numbers.joined(separator: ", ")), " + (average.map { "average rating \($0)" } ?? "no rating"))
        .accessibilityIdentifier("season-row")
    }
}
