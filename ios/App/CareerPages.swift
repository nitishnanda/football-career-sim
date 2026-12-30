import Charts
import SwiftUI

// The pages behind the Career tab. All of them are drawn from GAME.view('career').

/// One season: its totals, what he won, and every competition. The one he is in has more numbers.
struct SeasonPage: View {
    let career: CareerData
    let name: String

    var body: some View {
        // two rows when a recall split the season
        ForEach(Array(career.seasons.filter { $0.season == name }.enumerated()), id: \.offset) { _, season in
            PageTitle(title: name, note: [season.team, "Age \(season.age)", season.ovr.map { "Overall \($0)" }].compactMap(\.self).joined(separator: " · "))
            Card(inset: .rows) {
                Tiles(facts: season.line.facts(keeper: career.keeper))
                ForEach(season.stats ?? [], id: \.label) { Row(label: $0.label, value: $0.value) }
            }
            if !season.trophies.isEmpty {
                Card(title: "Trophies", inset: .rows) {
                    ForEach(Array(season.trophies.enumerated()), id: \.offset) { index, prize in
                        if index > 0 { Line() }
                        Label(prize.title, systemImage: prize.icon).padding(.vertical, 8).frame(minHeight: 48).accessibilityElement(children: .combine)
                    }
                }
            }
            Card(title: "By competition", inset: .rows) {
                if let groups = season.groups {
                    if groups.isEmpty { note("No matches played.") }
                    ForEach(groups, id: \.name) { group in
                        if let name = group.name { Text(name).font(.subheadline.weight(.semibold)).padding(.top, 14).accessibilityAddTraits(.isHeader) }
                        StatTable(rows: group.rows, keeper: career.keeper)
                    }
                } else { note("Only the totals of this season were saved." + ((career.club.since ?? career.country.since).map { " The breakdown starts from \($0)." } ?? "")) }
            }
        }
        if !career.seasons.contains(where: { $0.season == name }) { note("This season is not in your career.") }
    }

    private func note(_ text: String) -> some View { Text(text).foregroundStyle(Theme.secondary).padding(.vertical, 12).accessibilityIdentifier("season-note") }
}

struct PeaksPage: View {
    @Environment(Engine.self) private var engine
    let peaks: [CareerData.Peak]

    var body: some View {
        PageTitle(title: "When you peak", note: "The ages at which each side of your game is at its best.")
        if let age = engine.season?.player.age { Peaks(peaks: peaks, age: age) }
    }
}

/// What he earns and until when, then every move.
struct ContractPage: View {
    @Environment(Engine.self) private var engine
    let career: CareerData

    var body: some View {
        let retired = engine.season?.phase == "retired", contract = career.contract
        PageTitle(title: "Contract and transfers", note: retired ? career.when : nil)
        if !retired {
            Card(title: "Contract", inset: .rows) {
                Row(label: "Wage", value: contract.wage.map { "€\($0.formatted())k a week" } ?? "None", first: true)
                Row(label: contract.free ? "Ran out" : "Runs until", value: contract.until.map { contract.free ? "\($0), you are a free agent" : "\($0)" } ?? "No contract")
                Row(label: "Market value", value: career.value)
            }
        }
        ValueChart(values: career.values, moves: career.moves)
        Card(title: "Transfers", inset: .rows) {
            if career.moves.isEmpty { Text("No moves yet").foregroundStyle(Theme.secondary).frame(minHeight: 48) }
            ForEach(Array(career.moves.enumerated()), id: \.offset) { index, move in
                let how = ["loan": "Loan", "return": "Back from loan"][move.kind]
                LinkRow(page: nil, title: "\(move.from) → \(move.to)", note: [move.season, how].compactMap(\.self).joined(separator: " · "), value: move.fee, first: index == 0,
                        spoken: "\(move.season), from \(move.from) to \(move.to), " + (how?.lowercased() ?? (move.fee == "Free" ? "free transfer" : "for \(move.fee ?? "")")), identifier: "move")
            }
        }
    }
}

/// Any two of my seasons, side by side. The better number of each pair stands out.
struct ComparePage: View {
    let career: CareerData
    @State private var picked: [Int?] = [nil, nil]

    var body: some View {
        let all = career.seasons
        // to start with, the last season against the one before it (the list is newest first)
        let at = [picked[0] ?? min(1, all.count - 1), picked[1] ?? 0]
        let two = at.map { all[$0] }
        PageTitle(title: "Compare seasons", note: nil)
        Card(inset: .rows) {
            ForEach(0..<2, id: \.self) { side in
                if side > 0 { Line() }
                Pair { Text(side == 0 ? "First season" : "Second season") } trailing: {
                    Picker(side == 0 ? "First season" : "Second season", selection: Binding { at[side] } set: { picked[side] = $0 }) {
                        ForEach(Array(all.enumerated()), id: \.offset) { Text($1.season + ($1.loan ? " (loan)" : "")).tag($0) }
                    }
                    .accessibilityIdentifier("compare-\(side)")
                }
                .frame(minHeight: 48)
            }
        }
        Card(inset: .rows) {
            line("Club", two.map(\.club), first: true)
            line("Age", two.map { "\($0.age)" })
            line("Overall", two.map { $0.ovr.map(String.init) ?? "–" }, two.map { $0.ovr.map(Double.init) })
            line("Apps", two.map { "\($0.apps)" }, two.map { Double($0.apps) })
            line("Goals", two.map { "\($0.goals)" }, two.map { Double($0.goals) })
            line("Assists", two.map { "\($0.assists)" }, two.map { Double($0.assists) })
            if career.keeper { line("Clean sheets", two.map { $0.cleanSheets.map(String.init) ?? "–" }, two.map { $0.cleanSheets.map(Double.init) }) }
            line("Rating", two.map { $0.avg?.rating ?? "–" }, two.map(\.avg))
            line("Trophies", two.map { "\($0.trophies.count)" }, two.map { Double($0.trophies.count) })
        }
    }

    private func line(_ label: String, _ values: [String], _ numbers: [Double?] = [nil, nil], first: Bool = false) -> some View {
        let better: Int? = if let a = numbers[0], let b = numbers[1], a != b { a > b ? 0 : 1 } else { nil }
        return VStack(spacing: 0) {
            if !first { Line() }
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.footnote).foregroundStyle(Theme.secondary)
                HStack(alignment: .top, spacing: 12) {
                    ForEach(0..<2, id: \.self) { side in
                        Text(values[side]).fontWeight(.semibold).monospacedDigit().foregroundStyle(better == side ? Theme.accent : .white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.vertical, 10)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(label): \(values[0]) and \(values[1])" + (better.map { ", more in the \($0 == 0 ? "first" : "second")" } ?? ""))
            .accessibilityIdentifier("compare-line")
        }
    }
}

/// His market value season by season, with a line at each transfer that says where he went and for what.
private struct ValueChart: View {
    let values: [CareerData.Value]
    let moves: [CareerData.Move]

    /// Where on the line each move was made.
    private var marks: [(at: Double, move: CareerData.Move)] {
        moves.filter { $0.kind != "return" }.compactMap { move in values.firstIndex { $0.season == move.season }.map { (Double($0), move) } }
    }

    var body: some View {
        if !values.isEmpty {
            Card(title: "Market value") {
                Chart {
                    ForEach(marks, id: \.at) { mark in
                        RuleMark(x: .value("Season", mark.at)).foregroundStyle(Theme.divider)
                            .annotation(position: .top, spacing: 2, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                                VStack(spacing: 0) {
                                    Text(mark.move.to).lineLimit(1)
                                    Text(mark.move.fee ?? "Loan").foregroundStyle(Theme.accent)
                                }
                                .font(.caption2.weight(.semibold))
                            }
                            .accessibilityLabel("\(mark.move.season), from \(mark.move.from) to \(mark.move.to), \(mark.move.fee ?? "loan")")
                    }
                    ForEach(Array(values.enumerated()), id: \.offset) { at, point in
                        LineMark(x: .value("Season", Double(at)), y: .value("Value in millions", point.amount)).foregroundStyle(Theme.dash)
                        PointMark(x: .value("Season", Double(at)), y: .value("Value in millions", point.amount)).foregroundStyle(Theme.accent)
                            .accessibilityLabel(point.season).accessibilityValue(point.text)
                    }
                }
                .chartXScale(domain: values.count == 1 ? -1...1 : 0...Double(values.count - 1), range: .plotDimension(padding: 12))
                .chartXAxis {
                    AxisMarks(values: values.count == 1 ? [0] : [0, Double(values.count - 1)]) { mark in
                        AxisValueLabel(anchor: values.count == 1 ? .top : mark.index == 0 ? .topLeading : .topTrailing, collisionResolution: .disabled) {
                            Text(values[Int(mark.as(Double.self) ?? 0)].season)
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { mark in
                        AxisGridLine().foregroundStyle(Theme.divider)
                        AxisValueLabel { if let amount = mark.as(Double.self) { Text("€\(amount.formatted())M") } }
                    }
                }
                .frame(height: 220)
                .padding(.top, 28)
                .accessibilityIdentifier("value-chart")
                Text("Each point is a season, kept from \(values[0].season).").font(.footnote).foregroundStyle(Theme.secondary).padding(.top, 8)
            }
        }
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
        Card(inset: .rows) {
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

