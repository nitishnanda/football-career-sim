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
                let club = career.club, country = career.country, keeper = career.keeper
                Totals(title: "Club career", total: StatLine(name: "", apps: club.apps, goals: club.goals, assists: club.assists, cleanSheets: club.cleanSheets, minutes: club.minutes, avg: club.avg), keeper: keeper, minutes: true,
                       since: club.since, more: "Clubs, competitions and records", none: "No club matches yet", sheet: .club)
                Totals(title: "My country", total: StatLine(name: "", apps: country.caps, goals: country.goals, assists: country.assists, cleanSheets: country.cleanSheets, avg: country.avg), keeper: keeper, apps: "Caps",
                       since: country.since, more: "Competitions and years", none: "No matches for \(country.name) yet", sheet: .country)
                if !career.seasons.isEmpty { Seasons(seasons: career.seasons, keeper: keeper, since: club.since ?? country.since) }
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

/// A tile for each trophy, those with his team and then his own. Pressing one shows the seasons under its row, and closes the one that was open.
struct Trophies: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.dynamicTypeSize) private var textSize
    let trophies: [CareerData.Trophy]
    @State private var open: String?

    var body: some View {
        Card(title: "Trophies", inset: .rows) {
            if trophies.isEmpty { Text("Nothing won yet").foregroundStyle(Theme.secondary).frame(minHeight: 48) } else {
                VStack(alignment: .leading, spacing: 18) {
                    section("Team", trophies.filter { $0.kind != "award" })
                    section("Personal", trophies.filter { $0.kind == "award" })
                }
                .padding(.vertical, 14)
            }
        }
    }

    @ViewBuilder private func section(_ title: String, _ won: [CareerData.Trophy]) -> some View {
        let columns = textSize.stacksColumns ? 1 : 3, total = won.reduce(0) { $0 + $1.count }
        if !won.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack { Text(title).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading); Text("\(total)").monospacedDigit().foregroundStyle(Theme.secondary) }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(title), \(total) in all")
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(stride(from: 0, to: won.count, by: columns)), id: \.self) { start in
                    let row = won[start..<min(start + columns, won.count)]
                    HStack(spacing: 8) {
                        ForEach(row, id: \.name) { tile($0) }
                        ForEach(row.count..<columns, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }   // a short row keeps its tiles the same size
                    }
                    .fixedSize(horizontal: false, vertical: true)   // all as tall as the one with the longest name
                    if let trophy = row.first(where: { $0.name == open }) { seasons(trophy) }
                }
            }
        }
    }

    private func tile(_ trophy: CareerData.Trophy) -> some View {
        let isOpen = open == trophy.name
        let icon = Image(systemName: trophy.icon).font(.title2), count = Text("×\(trophy.count)").font(.title3.bold()).monospacedDigit()
        return Button { withAnimation(calm ? nil : .snappy) { open = isOpen ? nil : trophy.name } } label: {
            Group {
                if textSize.stacksColumns {
                    VStack(alignment: .leading, spacing: 6) { HStack(spacing: 12) { icon; count }; Text(trophy.name).multilineTextAlignment(.leading) }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                } else {
                    VStack(spacing: 4) { icon.frame(height: 30); count; Text(trophy.name).font(.footnote).multilineTextAlignment(.center) }
                        .padding(.vertical, 12).padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .background(Theme.fill, in: .rect(cornerRadius: 14))
            .overlay { if isOpen { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.accent, lineWidth: 1.5) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(trophy.name), won \(trophy.count == 1 ? "once" : "\(trophy.count) times")")
        .accessibilityValue(isOpen ? "expanded" : "collapsed")
        .accessibilityIdentifier("trophy")
    }

    private func seasons(_ trophy: CareerData.Trophy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(trophy.won, id: \.league) { won in
                VStack(alignment: .leading, spacing: 0) {
                    Text(won.league ?? trophy.name).fontWeight(.semibold)
                    Text(won.seasons.joined(separator: ", ")).monospacedDigit().foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("trophy-seasons")
            }
        }
        .font(.subheadline)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.background.opacity(0.4), in: .rect(cornerRadius: 14))
    }
}

/// A card of totals that opens the sheet with everything behind them.
private struct Totals: View {
    @Environment(Engine.self) private var engine
    let title: String
    let total: StatLine
    let keeper: Bool
    var apps = "Apps"
    var minutes = false
    let since: String?
    let more: String
    let none: String
    let sheet: Engine.Sheet

    var body: some View {
        Card(title: title, inset: .rows) {
            if total.apps == 0 { Text(none).foregroundStyle(Theme.secondary).padding(.vertical, 8).frame(minHeight: 48) } else {
                Button { engine.sheet = sheet } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Tiles(facts: total.facts(keeper: keeper, apps: apps))
                        if minutes { Row(label: "Minutes", value: total.minutes?.formatted() ?? "–") }
                        if let partial { Text(partial).font(.footnote).foregroundStyle(Theme.secondary).padding(.bottom, 12) }
                        Line()
                        HStack(spacing: 12) { Text(more).frame(maxWidth: .infinity, alignment: .leading); Arrow() }.padding(.vertical, 8).frame(minHeight: 48)
                    }
                    .multilineTextAlignment(.leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(([title] + facts + [partial].compactMap(\.self)).joined(separator: ", "))
                .accessibilityHint(more)
                .accessibilityIdentifier("open-" + sheet.rawValue)
            }
        }
    }

    private var facts: [String] { total.facts(keeper: keeper, apps: apps).map { "\($0.label) \($0.value == "–" ? "not known" : $0.value)" } + (minutes ? ["Minutes \(total.minutes?.formatted() ?? "not known")"] : []) }

    /// The totals that leave out the seasons before they were saved.
    private var partial: String? {
        let what = [minutes ? "minutes" : nil, keeper ? "clean sheets" : nil].compactMap(\.self).joined(separator: " and ")
        return since.flatMap { what.isEmpty ? nil : "\(what.prefix(1).uppercased() + what.dropFirst()) count from \($0)." }
    }
}

/// Newest first. Pressing one shows its competitions and closes the one that was open. The childhood years are behind a button once there is something better to show.
private struct Seasons: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var year = 52.0
    @ScaledMetric(relativeTo: .subheadline) private var apps = 36.0
    @ScaledMetric(relativeTo: .subheadline) private var number = 30.0
    @ScaledMetric(relativeTo: .subheadline) private var rating = 48.0
    @ScaledMetric(relativeTo: .subheadline) private var chevron = 22.0
    @State private var all = false
    @State private var open: String?
    let seasons: [CareerData.Season]
    let keeper: Bool
    /// The season the competitions are known from, when there are older ones.
    let since: String?

    var body: some View {
        let played = seasons.filter { $0.ovr != nil }, shown = all || played.isEmpty ? seasons : played
        Card(title: "Season by season", inset: .rows) {
            if !textSize.stacksColumns {
                columns("Season", "Club", keeper ? ["Apps", "CS"] : ["Apps", "G", "A"], "Rating", club: Theme.secondary) { Color.clear.frame(height: 0) }
                    .font(.footnote.weight(.semibold))
                    .padding(.top, 12).padding(.bottom, 8)
                    .accessibilityHidden(true)   // each row says what its numbers are
            }
            ForEach(shown, id: \.season) { season in
                let isOpen = open == season.season
                if season.ovr == nil {
                    row(season).accessibilityElement(children: .ignore).accessibilityLabel(spoken(season)).accessibilityIdentifier("season-row")   // childhood was never more than its totals
                } else {
                    Button { withAnimation(calm ? nil : .snappy) { open = isOpen ? nil : season.season } } label: { row(season).contentShape(.rect) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(spoken(season))
                        .accessibilityValue(isOpen ? "expanded" : "collapsed")
                        .accessibilityIdentifier("season-row")
                    if isOpen { competitions(season) }
                }
                if season.season != shown.last?.season { Line() }
            }
            if shown.count < seasons.count {
                Line()
                Button { all = true } label: {
                    Text("Show childhood seasons").fontWeight(.semibold).multilineTextAlignment(.leading).foregroundStyle(Theme.accent).padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private func competitions(_ season: CareerData.Season) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let groups = season.groups {
                if groups.isEmpty { note("No matches played.") }
                ForEach(groups, id: \.name) { group in
                    if let name = group.name { Text(name).font(.subheadline.weight(.semibold)).padding(.top, 14).accessibilityAddTraits(.isHeader) }
                    StatTable(rows: group.rows, keeper: keeper)
                }
            } else { note("Only the totals of this season were saved." + (since.map { " The breakdown starts from \($0)." } ?? "")) }
        }
        .padding(.horizontal, 12)
        .background(Theme.background.opacity(0.4), in: .rect(cornerRadius: 14))
        .padding(.horizontal, -8)
        .padding(.bottom, 12)
    }

    private func note(_ text: String) -> some View { Text(text).font(.subheadline).foregroundStyle(Theme.secondary).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("season-note") }

    private func columns(_ season: String, _ name: String, _ numbers: [String], _ average: String, club: Color = .white, @ViewBuilder arrow: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(season).frame(width: year, alignment: .leading)
            Text(name).foregroundStyle(club).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Array(numbers.enumerated()), id: \.offset) { Text($1).frame(width: $0 == 0 ? apps : number, alignment: .trailing) }
            Text(average).fontWeight(.semibold).foregroundStyle(club).frame(width: rating, alignment: .trailing)
            arrow().frame(width: chevron, alignment: .trailing)
        }
        .foregroundStyle(Theme.secondary)
        .multilineTextAlignment(.leading)
        .monospacedDigit()
    }

    private func line(_ season: CareerData.Season) -> StatLine { StatLine(name: season.club + (season.loan ? " (loan)" : ""), apps: season.apps, goals: season.goals, assists: season.assists, cleanSheets: season.cleanSheets, avg: season.avg) }

    private func spoken(_ season: CareerData.Season) -> String { "\(season.season), " + line(season).spoken(keeper: keeper) + (season.avg == nil ? ", no rating" : "") }

    @ViewBuilder private func row(_ season: CareerData.Season) -> some View {
        let line = line(season)
        if textSize.stacksColumns {
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(season.season).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity, alignment: .leading); arrow(season) }
                Text(line.name).fontWeight(.semibold)
                Text(line.parts(keeper: keeper).joined(separator: " · ").stacked(textSize)).foregroundStyle(Theme.secondary)
            }
            .multilineTextAlignment(.leading)
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
        } else {
            columns(String(season.season.dropFirst(2)), line.name, ["\(line.apps)"] + (keeper ? [line.cleanSheets.map(String.init) ?? "–"] : ["\(line.goals)", "\(line.assists)"]), line.average ?? "–") { arrow(season) }
                .font(.subheadline).padding(.vertical, 13)
        }
    }

    @ViewBuilder private func arrow(_ season: CareerData.Season) -> some View {
        if season.ovr != nil { Image(systemName: "chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent).rotationEffect(.degrees(open == season.season ? 180 : 0)) }
    }
}
