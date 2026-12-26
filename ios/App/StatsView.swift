import SwiftUI

/// The sheet behind Club career and My country on the Career tab. Every number comes from GAME.view('stats').
struct StatsSheet: View {
    let title: String
    let of: String

    var body: some View {
        SheetFrame(title: title, leave: "Close", news: false) {
            Loaded(name: "stats", params: ["of": of]) { StatsContent(stats: $0, named: of == "country") }
        }
    }
}

struct StatsContent: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let stats: StatsData
    /// Whether the totals need a heading of their own, because the sheet's title does not say whose they are.
    var named = false

    var body: some View {
        Card(title: named ? stats.total.name : nil, inset: .rows) {
            Tiles(facts: stats.total.facts(keeper: stats.keeper, apps: named ? "Caps" : "Apps"))
            Row(label: "Minutes", value: stats.total.minutes?.formatted() ?? "–")
            Row(label: "Won, drawn, lost", value: stats.total.results?.replacing("  ", with: textSize.isAccessibilitySize ? "\n" : "  ") ?? "–")
        }
        if let since = stats.since {
            Card { Text("The breakdown starts from \(since). Only apps, goals, assists and ratings were saved before that, so minutes\(stats.keeper ? ", clean sheets" : "") and results count from then.").font(.subheadline).foregroundStyle(Theme.secondary) }
                .accessibilityIdentifier("since")
        }
        ForEach(stats.sections, id: \.key) { StatCard(section: $0, keeper: stats.keeper) }
        if !stats.records.isEmpty {
            Card(title: "Records", inset: .rows) {
                ForEach(stats.records, id: \.label) { LinkRow(page: nil, title: $0.label, note: $0.text, value: $0.value, first: $0.label == stats.records.first?.label, spoken: $0.spoken, identifier: "record") }
            }
        }
    }
}

/// One breakdown. A long one starts with its first ten rows.
private struct StatCard: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let section: StatsData.Section
    let keeper: Bool
    @State private var open = false
    private let limit = 10

    var body: some View {
        Card(title: section.title, inset: .rows) {
            StatTable(rows: (open ? section.rows : Array(section.rows.prefix(limit))) + (section.before.map { [$0] } ?? []), keeper: keeper)
            if section.rows.count > limit {
                Line()
                Button { withAnimation(calm ? nil : .snappy) { open.toggle() } } label: {
                    Text(open ? "Show fewer" : "Show all \(section.rows.count)").fontWeight(.semibold).foregroundStyle(Theme.accent).padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("more-" + section.key)
            }
        }
    }
}

/// Apps, goals, assists, minutes and rating in columns, with the results under the name. At large text sizes each row's stats go under its name instead.
struct StatTable: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var small = 33.0
    @ScaledMetric(relativeTo: .subheadline) private var wide = 60.0
    @ScaledMetric(relativeTo: .subheadline) private var rating = 46.0
    let rows: [StatLine]
    let keeper: Bool

    var body: some View {
        if !textSize.stacksColumns {
            columns(name: Text(""), keeper ? ["Apps", "CS", "Min", "Rating"] : ["Apps", "G", "A", "Min", "Rating"])
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                .padding(.top, 12).padding(.bottom, 6)
                .accessibilityHidden(true)   // each row says what its numbers are
        }
        ForEach(Array(rows.enumerated()), id: \.offset) { index, line in
            if index > 0 { Line() }
            row(line)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(line.spoken(keeper: keeper))
                .accessibilityIdentifier("stat-line")
        }
    }

    @ViewBuilder private func row(_ line: StatLine) -> some View {
        if textSize.stacksColumns {
            VStack(alignment: .leading, spacing: 4) {
                Text(line.name).fontWeight(.semibold)
                Text((line.parts(keeper: keeper) + line.outcomes.map { "\($1) \($0)" }).joined(separator: " · ").stacked(textSize)).foregroundStyle(Theme.secondary)
            }
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
        } else {
            columns(name: VStack(alignment: .leading, spacing: 1) {
                Text(line.name)
                if let results = line.results { Text(results).font(.footnote).foregroundStyle(Theme.secondary) }
            }, ["\(line.apps)"] + (keeper ? [line.cleanSheets?.formatted() ?? "–"] : ["\(line.goals)", "\(line.assists)"]) + [line.minutes?.formatted() ?? "–", line.average ?? "–"])
                .font(.subheadline)
                .padding(.vertical, 9)
        }
    }

    private func columns(name: some View, _ values: [String]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            name.frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                Text(value).lineLimit(1).frame(width: index == values.count - 1 ? rating : index == values.count - 2 ? wide : small, alignment: .trailing)
            }
        }
        .monospacedDigit()
    }
}

extension DynamicTypeSize {
    /// A table of numbers runs out of room before the accessibility sizes start.
    var stacksColumns: Bool { self >= .xxLarge }
}

extension StatLine {
    var average: String? { avg?.formatted(.number.precision(.fractionLength(2))) }

    /// How many he won, drew and lost, or nothing when the results were not saved.
    var outcomes: [(name: String, count: Int)] {
        guard let won, let drawn, let lost else { return [] }
        return [("won", won), ("drawn", drawn), ("lost", lost)]
    }

    /// "W 15  D 7  L 4"
    var results: String? { outcomes.isEmpty ? nil : outcomes.map { "\($0.prefix(1).uppercased())\u{a0}\($1)" }.joined(separator: "  ") }

    func facts(keeper: Bool, apps name: String = "Apps") -> [Fact] {
        [Fact(label: name, value: "\(apps)")] + (keeper ? [Fact(label: "Clean sheets", value: cleanSheets.map(String.init) ?? "–")] : [Fact(label: "Goals", value: "\(goals)"), Fact(label: "Assists", value: "\(assists)")]) + [Fact(label: "Rating", value: average ?? "–")]
    }

    /// "12 apps", "3 goals" and so on, without what was not saved.
    func parts(keeper: Bool) -> [String] {
        func count(_ number: Int, _ word: String) -> String { "\(number.formatted()) \(word)" + (number == 1 ? "" : "s") }
        return [count(apps, "app")] + (keeper ? [cleanSheets.map { count($0, "clean sheet") }].compactMap(\.self) : [count(goals, "goal"), count(assists, "assist")])
            + [minutes.map { count($0, "minute") }, average.map { "rating \($0)" }].compactMap(\.self)
    }

    func spoken(keeper: Bool) -> String {
        ([name] + parts(keeper: keeper) + outcomes.map { "\($0) \($1)" }).joined(separator: ", ")
    }
}

private extension StatsData.Record {
    var spoken: String { [label, value, text?.replacing(" · ", with: ", ")].compactMap(\.self).joined(separator: ", ") }
}
